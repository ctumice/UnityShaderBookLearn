Shader "Unlit/SingleTexture" //使用基础纹理配合blinnphong模型着色
{
	Properties
	{
		_Color ("Color Tint",Color) = (1,1,1,1)
		_MainTex ("Main Tex",2D) = "white"{}  //2D为纹理属性的声明方式
		_Specular ("Specular",Color) = (1,1,1,1)
		_Gloss ("Gloss",Range(8.0,256)) = 20
	}
	SubShader
	{
		Pass{
			Tags { "LightMode"="ForwardBase"}

			CGPROGRAM
			#pragma vertex vert
			#pragma fragment frag
			#include "Lighting.cginc"
			
			fixed4 _Color;
			sampler2D _MainTex;
			float4 _MainTex_ST;
			fixed4 _Specular;
			float _Gloss;

			struct a2v{
				float4 vertex : POSITION;
				float3 normal :NORMAL;
				float4 texcoord :TEXCOORD0;  //存储模型的第一组纹理坐标

			};
			struct v2f{
				float4 pos : SV_POSITION;
				float3 worldNormal : TEXCOORD0;
				float3 worldPos: TEXCOORD1;
				float2 uv : TEXCOORD2;
			};
			v2f vert(a2v v){
				v2f o;
				o.pos = mul(UNITY_MATRIX_MVP,v.vertex);
				o.worldNormal = UnityObjectToWorldNormal(v.normal);
				o.worldPos = mul(_Object2World,v.vertex).xyz;

				o.uv = v.texcoord.xy*_MainTex_ST.xy +_MainTex_ST.zw;//使用纹理的属性值_MainTex_ST对顶点纹理uv进行变换，xy为缩放属性，zw为偏移属性，生成新的uv坐标用于采样。
				//OR USE built-in function: TRANSFORM_TEX(v.texcoord,_MainTex)
				
				return o;
			}
			fixed4 frag(v2f i):SV_Target{
				fixed3 worldNormal = normalize(i.worldNormal);
				fixed3 worldLightDir = normalize(UnityWorldSpaceLightDir(i.worldPos));
				
				fixed3 albedo = tex2D(_MainTex, i.uv).rgb *_Color.rgb;//tex2D(被采样纹理，float2型纹理坐标)，返回得到的纹素值，将其rgb值与Color属性rgb值乘积作为材质的反射率albedo

				fixed3 ambient = UNITY_LIGHTMODEL_AMBIENT.xyz *albedo;

				fixed3 diffuse = albedo * _LightColor0.rgb *saturate(dot(worldLightDir,worldNormal));

				fixed3 viewDir = normalize(UnityWorldSpaceViewDir(i.worldPos));
				fixed3 halfDir = normalize(viewDir + worldLightDir);
				fixed3 specular = _LightColor0.rgb * _Specular.rgb * pow(saturate(dot(halfDir,worldNormal)),_Gloss);

				return fixed4(diffuse + ambient +specular,1.0);
			}
			ENDCG

		}
	}
	FallBack "Specular"
	
	
}
