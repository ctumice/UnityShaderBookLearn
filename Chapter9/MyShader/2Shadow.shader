Shader "Unlit/Shadow"  //在Forwardshading的基础上让物体能够接受阴影投射，Unity使用屏幕空间的阴影投射技术，绘制阴影需要阴影映射纹理ShadowMap以及摄像机下的深度图,通过对比阴影映射纹理的深度值和深度图下片元的深度值来判断是否处于阴影中
//Fallback"Specular"中的Fallback调用了VertexLit.shader,渲染屏幕空间下的阴影映射纹理和摄像机深度图，使其能够向其他物体投射自己的阴影

{
	Properties
	{
		_Diffuse ("Color Tint",Color) = (1,1,1,1)
		_Specular ("Specular",Color) = (1,1,1,1)
		_Gloss ("Gloss",Range(8.0,256)) = 20
	}
	SubShader
	{
		Pass{
			Tags {"LightMode" = "ForwardBase"}

			CGPROGRAM

			#pragma multi_compile_fwdbase

			#pragma vertex vert
			#pragma fragment frag

			#include "Lighting.cginc"
			
			//计算阴影所用的宏
			#include "AutoLight.cginc" 

			fixed4 _Diffuse;
			fixed4 _Specular;
			float _Gloss;

			struct a2v{
				float4 vertex:POSITION;
				float3 normal:NORMAL;
			};
			struct v2f{
				float4 pos:SV_POSITION;
				float3 worldNormal :TEXCOORD0;//TEXCOORD：纹理坐标语义   n：插值寄存器索引（0-15）
				float3 worldPos :TEXCOORD1;
				SHADOW_COORDS(2)  //即unityShadowCoord4 _ShadowCoord : TEXCOORD2;声明一个用于对阴影纹理采样的坐标
			};

			v2f vert(a2v v){
				v2f o;
				o.pos = mul(UNITY_MATRIX_MVP,v.vertex);
				o.worldNormal = UnityObjectToWorldNormal(v.normal);
				o.worldPos = mul(_Object2World,v.vertex).xyz;

				TRANSFER_SHADOW(o);//计算v2f中声明的阴影纹理坐标

				return o;
			}

			fixed4 frag(v2f i):SV_Target{
				fixed3 worldNormal = normalize(i.worldNormal);
				fixed3 worldLightDir = normalize(_WorldSpaceLightPos0.xyz);
				fixed3 viewDir = normalize (UnityWorldSpaceViewDir(i.worldPos));//OR (_WorldSpaceCameraPos.xyz -i.worldPos.xyz)
				fixed3 halfDir = normalize(worldLightDir+viewDir);

				fixed3 ambient = UNITY_LIGHTMODEL_AMBIENT.xyz;//环境光应只在该Pass中计算一次
				fixed3 diffuse = _LightColor0.xyz * _Diffuse.xyz * saturate(dot(worldLightDir,worldNormal));
				fixed3 specular = _LightColor0.xyz *_Specular.xyz * pow(saturate(dot(worldNormal,halfDir)),_Gloss);
				fixed atten = 1.0;//认为平行光无衰减，令衰减值为1

				fixed shadow = SHADOW_ATTENUATION(i);//在片元着色器中使用计算好的_ShadowCoord坐标对阴影纹理等进行采样，计算阴影值

				return fixed4((ambient + diffuse + specular)*atten * shadow ,1.0);//叠加shadow
			}
			ENDCG
		}
		
		Pass{
			Tags {"LightMode" = "ForwardAdd"}

			Blend One One //开启混合模式，让每次调用AdditionalPass计算的光源光照效果与帧缓存中的光照效果叠加，即叠加所有除BasePass计算了之外的其他逐像素光源的光照效果
			CGPROGRAM
			#pragma multi_compile_fwdadd
			#pragma vertex vert
			#pragma fragment frag

			#include "Lighting.cginc"
			#include "AutoLight.cginc"

			fixed4 _Diffuse;
			fixed4 _Specular;
			float _Gloss;

			struct a2v{
				float4 vertex:POSITION;
				float3 normal:NORMAL;
			};
			struct v2f{
				float4 pos:SV_POSITION;
				float3 worldNormal :TEXCOORD0;
				float3 worldPos :TEXCOORD1;
			};

			v2f vert(a2v v){
				v2f o;
				o.pos = mul(UNITY_MATRIX_MVP,v.vertex);
				o.worldNormal = UnityObjectToWorldNormal(v.normal);
				o.worldPos = mul(_Object2World,v.vertex).xyz;
				return o;
			}

			fixed4 frag(v2f i):SV_Target{
				fixed3 worldNormal = normalize(i.worldNormal);

				//fixed3 worldLightDir = normalize(_WorldSpaceLightPos0.xyz);因光源类型多样，故需分类计算光照方向：
				#ifdef USING_DIRECTIONAL_LIGHT
						fixed3 worldLightDir = normalize(_WorldSpaceLightPos0.xyz);//直射光返回光照方向(x,y,z,0)
				#else
						fixed3 worldLightDir = normalize(_WorldSpaceLightPos0.xyz - i.worldPos.xyz);//对于_WorldSpaceLightPos0，非直射光返回光源位置(x,y,z,1)
				#endif

				
				fixed3 viewDir = normalize (UnityWorldSpaceViewDir(i.worldPos));
				fixed3 halfDir = normalize(worldLightDir+viewDir);


				//处理不同类型光源的衰减值
				#ifdef USING_DIRECTIONAL_LIGHT //平行光
						fixed atten = 1.0;
				#else 
						float3 lightCoord = mul(_LightMatrix0, float4(i.worldPos, 1)).xyz; //坐标变换，从世界空间到光源空间
				        fixed atten = tex2D(_LightTexture0, dot(lightCoord, lightCoord).rr).UNITY_ATTEN_CHANNEL;//将坐标各项平方，即点到光源的距离平方值x^2+y^2+z^2，根据距离平方值(不做开方运算以提高性能)对LUT贴图进行采样，得到光线衰减值
						
						/*使用数学方法计算atten
						float distance = length(_WorldSpaceLightPos0.xyz - i.worldPos.xyz);
						float atten = 1.0/distance;（线性衰减)
						*/
				#endif
			
				//fixed3 ambient = UNITY_LIGHTMODEL_AMBIENT.xyz;
				fixed3 diffuse = _LightColor0.xyz * _Diffuse.xyz *saturate(dot(worldLightDir,worldNormal));
				fixed3 specular = _LightColor0.xyz *_Specular.xyz * pow(saturate(dot(worldNormal,halfDir)),_Gloss);
				
				return fixed4((diffuse + specular)*atten,1.0);//AdditionalPass不需要ambient 以及自发光、逐顶点光照、SH光照部分
			}
			ENDCG
		}
	}
	FallBack "Specular" //使用了Specular中的fallback调用的VertexLit.shader中LightMode为ShadowCaster的Pass渲染阴影映射纹理和摄像机深度图，使其能够向其他物体投射自己的阴影,若注释掉，则该shader不会投射阴影。
}
