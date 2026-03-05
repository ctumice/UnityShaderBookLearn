Shader "Unlit/FogWithNoise"
{
	Properties
	{
		_MainTex ("Base(RGB)", 2D) = "white" {}
		_FogDensity ("FogDensity", Float) = 1.0
		_FogColor ("FogColor", Color) = (1, 1, 1, 1)
		_FogStart ("FogStart", Float) = 0.0
		_FogEnd ("FogEnd", Float) = 1.0
		_NoiseTex("NoiseTexture",2D) = "white"{}
		_FogXSpeed("FogXSpeed",Float) =0.1
		_FogYSpeed("FogYSpeed",Float) = 0.1
		_NoiseAmount("NoiseAmount",Float) =1
	}
	SubShader
	{
		CGINCLUDE

		#include "UnityCG.cginc"

		float4x4 _FrustumCornersRay;

		sampler2D _MainTex;
		half4 _MainTex_TexelSize;
		sampler2D _CameraDepthTexture;//Unity会自动将得到的深度纹理传递
		half _FogDensity;
		fixed4 _FogColor;
		float _FogStart;
		float _FogEnd;
		sampler2D _NoiseTex;
		half _FogXSpeed;
		half _FogYSpeed;
		half _NoiseAmount;

		
		struct v2f{
			float4 pos:SV_POSITION;
			half2 uv:TEXCOORD0;
			half2 uv_depth:TEXCOORD1;
			float4 interpolatedRay : TEXCOORD2;
		};
		v2f vert (appdata_img v){
			v2f o;
			o.pos = mul(UNITY_MATRIX_MVP,v.vertex);

			o.uv = v.texcoord;
			o.uv_depth = v.texcoord;

			#if UNITY_UV_STARTS_AT_TOP
			if(_MainTex_TexelSize.y <0){
				o.uv_depth.y = 1 - o.uv_depth.y;
			}
			#endif
			
			
			int index = 0;
			if(v.texcoord.x<0.5 && v.texcoord.y<0.5){
				index = 0;
			}else if(v.texcoord.x>0.5 && v.texcoord.y<0.5){
				index = 1;
			}else if(v.texcoord.x>0.5 && v.texcoord.y>0.5 ){
				index = 2;
			}else index = 3;
			
			#if UNITY_UV_STARTS_AT_TOP
			if(_MainTex_TexelSize.y <0){
				index = 3-index;
			}
			#endif
			o.interpolatedRay = _FrustumCornersRay[index];

			return o;
		}

		fixed4 frag(v2f i):SV_Target{
			float linearDepth = LinearEyeDepth(SAMPLE_DEPTH_TEXTURE(_CameraDepthTexture,i.uv_depth)); //对深度纹理进行采样（得到的是z—buffer存储的裁剪空间下的非线性深度）后获取视角空间下的线性深度值
			float3 worldPos = _WorldSpaceCameraPos + linearDepth * i.interpolatedRay.xyz; //点的世界坐标=相机位置+相机到点的向量

			float2 speed = _Time.y * float2(_FogXSpeed,_FogYSpeed);
			float noise = (tex2D(_NoiseTex,i.uv+speed).r-0.5)*_NoiseAmount;

			float fogDensity = (_FogEnd - worldPos.y)/(_FogEnd - _FogStart);
			fogDensity = saturate(fogDensity*_FogDensity*(1+noise));

			fixed4 finalColor = tex2D(_MainTex,i.uv);
			finalColor.rgb = lerp(finalColor,_FogColor,fogDensity);//插值得到最终像素颜色
			
			return finalColor;
		}


		ENDCG

		Pass
		{
			ZTest Always Cull Off ZWrite Off
			CGPROGRAM

			#pragma vertex vert
			#pragma fragment frag

			ENDCG
		}
	}
	Fallback Off
}
