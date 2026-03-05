Shader "Unity Shaders Book/Chapter 6/Diffuse Vertex-Level" {  //逐顶点光照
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
				fixed3 color : COLOR;
			};
			
			v2f vert(a2v v) {
				v2f o;
				// Transform the vertex from object space to projection space
				o.pos = mul(UNITY_MATRIX_MVP, v.vertex);//转换顶点坐标到裁剪空间
				
				// Get ambient term
				fixed3 ambient = UNITY_LIGHTMODEL_AMBIENT.xyz;
				
				// Transform the normal from object space to world space
				fixed3 worldNormal = normalize(mul(v.normal, (float3x3)_World2Object));//通过逆转置矩阵将法线从模型空间转换到世界空间（用法线乘逆矩阵实现转置效果，法线为向量只需3x3部分）
				// Get the light direction in world space
				fixed3 worldLight = normalize(_WorldSpaceLightPos0.xyz);
				// Compute diffuse term 
				fixed3 diffuse = _LightColor0.rgb * _Diffuse.rgb * saturate(dot(worldNormal, worldLight));//diffuse = (c_light* m_diffuse)*max(0,(normal dot light))
				
				o.color = ambient + diffuse;//环境光叠加漫反射
				
				return o;
			}
			
			fixed4 frag(v2f i) : SV_Target {
				return fixed4(i.color, 1.0);
			}
			
			ENDCG
		}
	}
	FallBack "Diffuse"
}
