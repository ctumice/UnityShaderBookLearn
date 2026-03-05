Shader "Unlit/MaskTextureMat"//使用高光遮罩纹理控制模型高光范围
{
	Properties
	{
		_Color ("Color Tint",Color) = (1,1,1,1)
		_MainTex ("Texture", 2D) = "white" {}
		_Specular ("Specular",Color) = (1,1,1,1)
		_Gloss ("Gloss",Range(8.0,256))= 20.0

		_BumpMap ("BumpMap",2D) = "bump"{}
		_BumpScale ("BumpScale",Float) = 1.0

		_SpecularMask ("SpecularMask",2D) = "white"{}//高光反射遮罩纹理
		_SpecularScale ("SpecularScale",Float) = 1.0//遮罩纹理影响系数

	}
	SubShader
	{
		Pass{
			Tags {"LightMode" = "ForwardBase"}

			CGPROGRAM
			#pragma vertex vert
			#pragma fragment frag
			#include "Lighting.cginc"

			fixed4 _Color;
			sampler2D _MainTex;
			float4 _MainTex_ST;//_MainTex,_Bumpmap,_SpecularMask共同使用在_Maintex中定义的偏移缩放系数
			fixed4 _Specular;
			float _Gloss;
			sampler2D _BumpMap;
			float _BumpScale;
			sampler2D _SpecularMask;
			float _SpecularScale;



		
		
	struct a2v{
		float4 vertex :POSITION;
		float3 normal :NORMAL;
		float4 tangent :TANGENT;
		float4 texcoord :TEXCOORD0;//通过语义获取模型uv，从顶点着色器到片元着色器之间，GPU会自动对 TEXCOORDn 数据进行插值
	};
	struct v2f{
		float4 pos : SV_POSITION;
		float2 uv :TEXCOORD0;
		float3 lightDir : TEXCOORD1;
		float3 viewDir : TEXCOORD2;
	};

	v2f vert (a2v v){
		v2f o;
		o.pos = mul(UNITY_MATRIX_MVP,v.vertex);//即使片元着色器未显式使用i.pos，o.pos仍然被用于光栅化与深度缓冲
		o.uv.xy = v.texcoord.xy *_MainTex_ST.xy + _MainTex_ST.zw;
		TANGENT_SPACE_ROTATION;
		o.lightDir = mul(rotation,ObjSpaceLightDir(v.vertex).xyz);
		o.viewDir = mul(rotation,ObjSpaceViewDir(v.vertex).xyz);
		return o;
	}

	fixed4 frag (v2f i):SV_Target{
		fixed3 tangentLightDir = normalize(i.lightDir);
		fixed3 tangentViewDir = normalize(i.viewDir);
		fixed3 tangentNormal = UnpackNormal(tex2D(_BumpMap,i.uv));
		tangentNormal.xy *= _BumpScale;
		tangentNormal.z = sqrt(1-saturate(dot(tangentNormal.xy,tangentNormal.xy)));

		fixed3 albedo = tex2D(_MainTex,i.uv).rgb * _Color.rgb;
		fixed3 ambient = UNITY_LIGHTMODEL_AMBIENT.rgb * albedo;
		fixed3 diffuse = _LightColor0.rgb * albedo * max(0,dot(tangentLightDir,tangentNormal));

		fixed3 halfDir = normalize(tangentViewDir+tangentLightDir);
		//采样高光遮罩纹理的r通道值(在这里从三个通道采样的值都一样)，与影响系数相乘作为遮罩数值
		fixed specularMask = tex2D(_SpecularMask , i.uv).r * _SpecularScale;
		//原specular公式再乘上遮罩
		fixed3 specular = _LightColor0.rgb * _Specular.rgb *pow (max(0,dot(tangentNormal,halfDir)),_Gloss)*specularMask;

		return fixed4(ambient+diffuse+specular,1.0);
	}
	ENDCG
	}
	}
Fallback "Specular"
}
