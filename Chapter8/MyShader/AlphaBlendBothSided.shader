Shader "Unlit/AlphaBlendBothSided"
{
	Properties{
		_Color ("Color Tint",Color) = (1,1,1,1)
		_MainTex ("Main Tex",2D) = "white"{}
		_AlphaScale ("Alpha Scale",Range(0,1)) = 1
	}

	SubShader{
		Tags {"Queue" = "Transparent""IgnoreProjector" = "True" "RenderType" = "Transparent"}

		Pass {
			Tags {"LightMode" = "ForwardBase"}
			Cull Front		//第一个Pass渲染背面，其他代码与AlphaBlend的Shader相同
			ZWrite Off		
		
			Blend SrcAlpha OneMinusSrcAlpha //定义原颜色和目标颜色的混合因子
			
			CGPROGRAM

			#pragma vertex vert
			#pragma fragment frag
			#include "Lighting.cginc"

			fixed4 _Color;
			sampler2D _MainTex;
			float4 _MainTex_ST;
			fixed _AlphaScale;

			struct a2v{
				float4 vertex :POSITION;
				float3 normal :NORMAL;
				float4 texcoord :TEXCOORD0;
			};
			struct v2f{
				float4 pos :SV_POSITION;
				float3 worldNormal : TEXCOORD0;
				float3 worldPos : TEXCOORD1;
				float2 uv:TEXCOORD2;
			};

			v2f vert(a2v v){
				v2f o;
				o.pos = mul(UNITY_MATRIX_MVP,v.vertex);

				o.worldNormal = UnityObjectToWorldNormal(v.normal);

				o.worldPos = mul(_Object2World,v.vertex).xyz;

				o.uv = TRANSFORM_TEX(v.texcoord,_MainTex);
				//equals to o.uv = v.texcoord.xy * _MainTex_ST.xy + _MainTex_ST.zw;
				return o;
			}
			fixed4 frag(v2f i):SV_Target{
				fixed3 worldNormal = normalize(i.worldNormal);
				fixed3 worldLightDir = normalize(UnityWorldSpaceLightDir(i.worldPos));

				fixed4 texColor = tex2D(_MainTex,i.uv);
			
				
				fixed3 albedo = texColor.rgb *_Color.rgb;
				fixed3 ambient = UNITY_LIGHTMODEL_AMBIENT *albedo;
				fixed3 diffuse = _LightColor0.rgb *albedo *max(0,dot(worldNormal,worldLightDir));

				return fixed4 (ambient+diffuse,texColor.a * _AlphaScale);
				
			}
			ENDCG
		}

				Pass {
			Tags {"LightMode" = "ForwardBase"}
			Cull Back		//第二个Pass渲染正面，其他代码与AlphaBlend的Shader相同
			ZWrite Off		
		
			Blend SrcAlpha OneMinusSrcAlpha //定义原颜色和目标颜色的混合因子
			
			CGPROGRAM

			#pragma vertex vert
			#pragma fragment frag
			#include "Lighting.cginc"

			fixed4 _Color;
			sampler2D _MainTex;
			float4 _MainTex_ST;
			fixed _AlphaScale;

			struct a2v{
				float4 vertex :POSITION;
				float3 normal :NORMAL;
				float4 texcoord :TEXCOORD0;
			};
			struct v2f{
				float4 pos :SV_POSITION;
				float3 worldNormal : TEXCOORD0;
				float3 worldPos : TEXCOORD1;
				float2 uv:TEXCOORD2;
			};

			v2f vert(a2v v){
				v2f o;
				o.pos = mul(UNITY_MATRIX_MVP,v.vertex);

				o.worldNormal = UnityObjectToWorldNormal(v.normal);

				o.worldPos = mul(_Object2World,v.vertex).xyz;

				o.uv = TRANSFORM_TEX(v.texcoord,_MainTex);
				//equals to o.uv = v.texcoord.xy * _MainTex_ST.xy + _MainTex_ST.zw;
				return o;
			}
			fixed4 frag(v2f i):SV_Target{
				fixed3 worldNormal = normalize(i.worldNormal);
				fixed3 worldLightDir = normalize(UnityWorldSpaceLightDir(i.worldPos));

				fixed4 texColor = tex2D(_MainTex,i.uv);
			
				
				fixed3 albedo = texColor.rgb *_Color.rgb;
				fixed3 ambient = UNITY_LIGHTMODEL_AMBIENT *albedo;
				fixed3 diffuse = _LightColor0.rgb *albedo *max(0,dot(worldNormal,worldLightDir));

				return fixed4 (ambient+diffuse,texColor.a * _AlphaScale);
				
			}
			ENDCG
		}
	}
	Fallback "Transparent/VertexLit"
}
