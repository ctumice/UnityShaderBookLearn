Shader "Unlit/Refraction"//折射
{
	Properties{
		_Color("Color Tint",Color) = (1,1,1,1)
		_RefractColor("RefractionColor",Color) = (1,1,1,1)
		_RefractAmount("Refraction Amount",Range(0,1))= 1
		_RefractRatio("Refraction Ratio",Range(0.1,1)) = 0.5
		_CubeMap("Refraction Cubemap" ,Cube) = "_Skybox"{}

}
SubShader{
	Tags {"RenderType" = "Opaque" "Queue"="Geometry"}
	Pass{
		Tags {"LightMode" = "ForwardBase"}
		CGPROGRAM
		#pragma multi_compile_fwdbase

		#pragma vertex vert
		#pragma fragment frag

		#include "Lighting.cginc"
		#include "AutoLight.cginc"

		fixed4 _Color;
		fixed4 _RefractColor;
		float _RefractAmount;
		fixed _RefractRatio;
		samplerCUBE _CubeMap;

		struct a2v {
			float4 vertex:POSITION;
			float3 normal :NORMAL;

		};

		struct v2f{
			float4 pos:SV_POSITION;
			float3 worldPos :TEXCOORD0;
			fixed3 worldNormal :TEXCOORD1;
			fixed3 worldViewDir : TEXCOORD2;
			fixed3 worldRefr : TEXCOORD3;
			SHADOW_COORDS(4)
		};

		v2f vert(a2v v){
			v2f o;
			o.pos = mul(UNITY_MATRIX_MVP,v.vertex);
			o.worldPos = mul(_Object2World,v.vertex).xyz;
			o.worldNormal = UnityObjectToWorldNormal(v.normal);
			o.worldViewDir = UnityWorldSpaceViewDir(o.worldPos);

			o.worldRefr = refract(-normalize(o.worldViewDir),normalize(o.worldNormal),_RefractRatio);//计算折射方向，视角向量和法向量需归一化，第三个变量为透射比即两个介质的折射率比值，返回折射光线方向，模长与入射向量相同

			return o;
		}

		fixed4 frag(v2f i):SV_Target{
			fixed3 worldNormal = normalize(i.worldNormal);
			fixed3 	worldViewDir = normalize(i.worldViewDir);
			fixed3 worldLightDir = UnityWorldSpaceLightDir(i.worldPos);
			
			float3 ambient = UNITY_LIGHTMODEL_AMBIENT.rgb;
			float3 diffuse = _LightColor0.rgb *_Color* max(0,dot(worldNormal,worldLightDir));
			fixed3 refraction = texCUBE(_CubeMap,i.worldRefr).rgb * _RefractColor.rgb;//使用计算得的折射方向采样立方体环境纹理

			UNITY_LIGHT_ATTENUATION(atten,i,i.worldPos);

			fixed3 color = ambient+ lerp(diffuse , refraction , _RefractAmount);
			return fixed4(color,1.0);
		}

		ENDCG
}
}
FallBack "Reflective/Vertexlit"

}