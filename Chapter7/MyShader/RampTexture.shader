Shader "Unlit/RampTexture"	//使用ramp图控制漫反射效果
							//需要把ramp图设置为clamp模式避免因浮点数精度问题在repeat模式下导致边缘位置的采样错误
{
	Properties
	{
		_Color ("Color Tint",Color) = (1,1,1,1)
		_RampTex ("RampTex", 2D) = "white" {}
		_Specular ("Specular",Color) = (1,1,1,1)
		_Gloss ("Gloss",Range(8.0,256)) = 20

	}
	SubShader{
		Pass{
			Tags {"Lightmode" = "ForwardBase"}

			CGPROGRAM
			#pragma vertex vert
			#pragma fragment frag

			#include "Lighting.cginc"

			fixed4 _Color;
			sampler2D _RampTex;
			float4 _RampTex_ST;
			fixed4 _Specular;
			float _Gloss;

			struct a2v{
				float4 vertex :POSITION;
				float3 normal :NORMAL;
				float4 texcoord:TEXCOORD0;

			};
			struct v2f{
				float4 pos :SV_POSITION;
				float3 worldNormal :TEXCOORD0;
				float3 worldPos: TEXCOORD1;
				float2 uv :TEXCOORD2;
			};

			v2f vert (a2v v){
				v2f o;
				o.pos = mul(UNITY_MATRIX_MVP,v.vertex);
				o.worldNormal = UnityObjectToWorldNormal(v.normal);
				o.worldPos = mul(_Object2World,v.vertex).xyz;
				o.uv = TRANSFORM_TEX(v.texcoord,_RampTex);
				return o;
			}
			fixed4 frag(v2f i):SV_Target{
				fixed3 worldNormal = normalize(i.worldNormal);
				fixed3 worldLightDir = normalize(UnityWorldSpaceLightDir(i.worldPos));

				fixed3 ambient = UNITY_LIGHTMODEL_AMBIENT.xyz;

				fixed halfLambert = 0.5 * dot(worldLightDir,worldNormal)+0.5;//映射成半兰伯特模型，即到[0，1]便于下面采样
				fixed3 diffuseColor = tex2D(_RampTex, fixed2(halfLambert, halfLambert)).rgb * _Color.rgb;
				//使用halflambert的值作为uv对ramp图采样，即沿对角线采样，采样到的位置的颜色再与材质颜色_Color相乘得到漫反射颜色。
				
				fixed3 diffuse = _LightColor0.rgb *diffuseColor;
				fixed3 viewDir = normalize(UnityWorldSpaceViewDir(i.worldPos));
				fixed3 halfDir = normalize(worldLightDir+viewDir);
				fixed3 specular = _LightColor0.rgb * _Specular.rgb *pow (max(0,dot(halfDir,worldNormal)),_Gloss);
				return fixed4(ambient+diffuse+specular,1.0);

			}
			ENDCG
		}

	}
	FallBack "Specular"
	
}
