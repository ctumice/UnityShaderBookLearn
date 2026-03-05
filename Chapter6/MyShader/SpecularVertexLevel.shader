Shader "Unlit/SpecularVertexLevel"  //与逐像素光照相比高光效果差很多
{
	Properties
	{
		_Diffuse ("Diffuse",Color)= (1,1,1,1)
		_Specular ("Specular",Color) = (1,1,1,1)  //控制高光反射颜色
		_Gloss ("Gloss",Range (8.0 ,256)) = 20  //控制高光区域大小
	}
	SubShader{
		Pass{
			Tags {"LightMode" = "ForwardBase"} //定义光照模式后才能得到Unity内置的光照变量如_LightColor0等

			CGPROGRAM

			#pragma vertex vert
			#pragma fragment frag

			#include "Lighting.cginc" //用于获取内置变量



			fixed4 _Diffuse;   //定义同名同类型变量以使用Properties中声明的属性
			fixed4 _Specular;
			float _Gloss;  

			struct a2v {
				fixed4 vertex :POSITION;
				fixed3 normal: NORMAL;
			};
			struct v2f {
				fixed4 pos : SV_POSITION;
				fixed3 color :COLOR;
			};

			v2f vert(a2v v){
				v2f o;
				o.pos = mul(UNITY_MATRIX_MVP,v.vertex);
				fixed3 ambient = UNITY_LIGHTMODEL_AMBIENT;
				fixed3 worldNormal = normalize(mul(v.normal,(float3x3)_World2Object));
				fixed3 worldLightDir = normalize(_WorldSpaceLightPos0.xyz);
				fixed3 diffuse = _LightColor0.rgb * _Diffuse.rgb * saturate(dot(worldNormal,worldLightDir));

				fixed3 reflectDir = normalize(reflect(-worldLightDir,worldNormal));//reflect函数计算反射光向量，要求入射光指向顶点，故加负号
				fixed3 viewDir = normalize(_WorldSpaceCameraPos.xyz - mul(_Object2World,v.vertex).xyz);
				fixed3 specular = _LightColor0.rgb *_Specular.rgb * pow(saturate(dot(reflectDir,viewDir)),_Gloss);

				o.color = ambient +diffuse +specular;
				return o;
			}
			fixed4 frag(v2f i):SV_Target{
				return fixed4(i.color,1.0);
			}

			ENDCG

		}
	}	
	FallBack "Specular"
}
