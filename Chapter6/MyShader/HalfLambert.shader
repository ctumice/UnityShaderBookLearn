Shader "Unlit/HalfLambert"
{
	Properties {
		_Diffuse ("Diffuse", Color) = (1, 1, 1, 1)//修改diffuse颜色
	}
	SubShader {
		Pass { 
			Tags { "LightMode"="ForwardBase" }  //标签定义了该Pass在光照流水线中的角色
		
			CGPROGRAM
			
			#pragma vertex vert
			#pragma fragment frag
			
			#include "Lighting.cginc"
			
			fixed4 _Diffuse;
			
			struct a2v {
				float4 vertex : POSITION;
				float3 normal : NORMAL;
			};
			
			struct v2f {
				float4 pos : SV_POSITION;
				fixed3 worldNormal:TEXCOORD0 ;
			};
			
			v2f vert(a2v v) {  //顶点着色器只需转换顶点坐标与法线
				v2f o;
				// Transform the vertex from object space to projection space
				o.pos = mul(UNITY_MATRIX_MVP, v.vertex);//转换顶点坐标到裁剪空间
				
				// Transform the normal from object space to world space
				o.worldNormal = mul(v.normal, (float3x3)_World2Object);

				return o;
			}
			
			fixed4 frag(v2f i) : SV_Target {
				fixed3 ambient = UNITY_LIGHTMODEL_AMBIENT.xyz;
				fixed3 worldNormal = normalize(i.worldNormal);
				fixed3 worldLightDir = normalize(_WorldSpaceLightPos0.xyz);
				fixed halfLambert =0.5 + 0.5*dot(worldNormal,worldLightDir) ;  //在DiffusePixelLevel基础上修改为半兰伯特光照模型
				
				fixed3 diffuse = _LightColor0.rgb * _Diffuse.rgb * halfLambert;

				fixed3 color = ambient + diffuse ;



				return fixed4(color, 1.0);
			}
			
			ENDCG
		}
	}
	FallBack "Diffuse"
}