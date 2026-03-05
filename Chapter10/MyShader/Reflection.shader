Shader "Unlit/Reflection"
{
	Properties{
		_Color ("Color Tint",Color) = (1,1,1,1)
		_ReflectColor ("ReflectionColor",Color) = (1,1,1,1)
		_ReflectAmount ("Reflect Amount", Range(0, 1)) = 1
		
		_Cubemap ("Reflection Map", Cube) = "_Skybox"{}
	}
	Subshader{
		Tags {"RenderType" = "Opaque" "Queue" = "Geometry"}
		
		Pass{
			Tags { "LightMode" = "ForwardBase"}
			
			CGPROGRAM

			#pragma multi_compile_fwdbase
		
			#pragma vertex vert
			#pragma fragment frag

			#include "Lighting.cginc"
			#include "AutoLight.cginc"

			fixed4 _Color;
			fixed4 _ReflectColor;
			float _ReflectAmount;
			samplerCUBE _Cubemap;

			struct a2v{
				float4 vertex:POSITION;
				float3 normal:NORMAL;

			};
			struct v2f{
				float4 pos:SV_POSITION;
				float3 worldPos :TEXCOORD0;
				float3 worldNormal :TEXCOORD1;
				float3 worldViewDir :TEXCOORD2;
				float3 worldRefl : TEXCOORD3;
				SHADOW_COORDS(4)
			};

			v2f vert(a2v v){
				v2f o;
				o.pos = mul(UNITY_MATRIX_MVP,v.vertex);
				o.worldPos = mul(_Object2World,v.vertex).xyz;
				o.worldNormal =  UnityObjectToWorldNormal(v.normal);
				o.worldViewDir = UnityWorldSpaceViewDir(o.worldPos);

				o.worldRefl = reflect(-o.worldViewDir,o.worldNormal);//通过视线和法向求得反射反向（即光线入射方向）,用于片元着色器中利用该方向采样环境纹理
				//也可以选择在片元着色器中计算反射方向以求更精致的效果

				TRANSFER_SHADOW(o);

				return o;
			}

			fixed4 frag(v2f i):SV_Target{
				fixed3 worldNormal = normalize(i.worldNormal);
				fixed3 worldViewDir = normalize(i.worldViewDir);
				fixed3 worldLightDir = normalize(UnityWorldSpaceLightDir(i.worldPos));
				//因为只需方向变量，不需要对worldRefl归一化
				
				fixed3 ambient = UNITY_LIGHTMODEL_AMBIENT.xyz;
				fixed3 diffuse = _LightColor0.rgb * _Color.rgb * max(0,dot(worldNormal,worldLightDir));

				fixed3 reflection = texCUBE(_Cubemap,i.worldRefl).rgb * _ReflectColor.rgb;//采样立方体环境纹理

				UNITY_LIGHT_ATTENUATION(atten,i,i.worldPos);

				fixed3 color = ambient+ lerp(diffuse,reflection,_ReflectAmount) *atten; //混合diffuse和reflection颜色
				return fixed4(color,1.0);

			}
			ENDCG
		}
		
		
	}
	Fallback "Reflective/VertexLit"
}
