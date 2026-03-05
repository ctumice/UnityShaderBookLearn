Shader "Unlit/ToonShading"//带描边的基本卡渲
{
	Properties
	{	
		_Color ("Color Tint",Color) = (1,1,1,1)
		_MainTex ("MainTex", 2D) = "white" {}
		_Ramp ("RampTexture",2D) = "white"{}
		_Outline ("Outline",Range(0,1)) = 0.1	//描边粗细
		_OutlineColor ("OutlineColor",Color) = (0,0,0,1)
		_Specular("Specular",Color) = (1,1,1,1)
		_SpecularScale("SpecularScale",Range(0,0.1)) = 0.01
	}
	SubShader//描边通过双Pass分别渲染背正面实现
	{	
		Tags {"RenderType" = "Opaque" "Queue" = "Geometry"}
		Pass{ 
			NAME "OUTLINE"
			Cull Front//剔除正面

			CGPROGRAM
			#pragma vertex vert
			#pragma fragment frag
			
			#include "UnityCG.cginc"
			float _Outline;			
			fixed4 _OutlineColor;
			
			struct a2v{
				float4 vertex:POSITION;
				float3 normal:NORMAL;
			};
			struct v2f{
				float4 pos:SV_POSITION;
			};
			v2f vert(a2v v){
				v2f o;
				///先把顶点坐标和法线转换到视角空间，基于摄像机视角偏移，让描边效果稳定且只朝向摄像机方向-z扩张，不会出现转动视角描边粗细不稳定的现象
				float4 pos = mul(UNITY_MATRIX_MV,v.vertex);
				float3 normal = mul((float3x3)UNITY_MATRIX_IT_MV,v.normal);//对法线变换需要使用MV的逆转置矩阵(Inverse Transpose)以消除缩放的影响
				normal.z = -0.5; //统一z分量，归一化后让法线更加扁平，减少拓展的背面遮挡正面的情况
				normal = normalize(normal);
				pos = pos + float4(normal,0) * _Outline; //沿法线移动顶点，达到拓展背面的效果
				o.pos = mul(UNITY_MATRIX_P,pos);
				return o;
			}
			float4 frag(v2f i):SV_Target{
				return float4(_OutlineColor.rgb,1);
			}
			ENDCG
		}
		
		Pass
		{	
			Tags { "LightMode" = "ForwardBase" }
			Cull Back//剔除背面


			CGPROGRAM
			#pragma vertex vert
			#pragma fragment frag

			#pragma multi_compile_fwdbase
			
			#include "Lighting.cginc"
			#include "AutoLight.cginc"
			#include "UnityCG.cginc"
			#include "UnityShaderVariables.cginc"

			float4 _Color;
			sampler2D _MainTex;
			float4 _MainTex_ST;
			sampler2D _Ramp;
			fixed4 _Specular;
			fixed _SpecularScale;
			
			struct a2v{
				float4 vertex:POSITION;
				float3 normal:NORMAL;
				float4 texcoord:TEXCOORD0;
				float4 tangent:TANGENT;
			};

			struct v2f
			{
				float4 pos:POSITION;
				float2 uv:TEXCOORD0;
				float3 worldNormal:TEXCOORD1;
				float3 worldPos:TEXCOORD2;
				SHADOW_COORDS(3)
			};

	
			v2f vert (a2v v)
			{
				v2f o;

				o.pos = mul(UNITY_MATRIX_MVP,v.vertex);
				o.uv = TRANSFORM_TEX (v.texcoord,_MainTex);
				o.worldNormal = mul(v.normal,(float3x3)_World2Object);//效果同UnityObjectToWorldNormal(v.normal); 		对法线变换需要使用object2world的逆转置矩阵以消除缩放的影响
				o.worldPos = mul(_Object2World,v.vertex).xyz;

				TRANSFER_SHADOW(o);
				return o;
			}
			
			fixed4 frag (v2f i) : SV_Target 
			{
				fixed3 worldNormal = normalize(i.worldNormal);
				fixed3 worldLightDir = normalize(UnityWorldSpaceLightDir(i.worldPos));
				fixed3 worldSpaceViewDir = normalize(UnityWorldSpaceViewDir(i.worldPos));
				fixed3 worldHalfDir = normalize(worldLightDir+worldSpaceViewDir);

				fixed4 c = tex2D(_MainTex,i.uv);
				fixed3 albedo = c.rgb *_Color.rgb;
				fixed3 ambient = UNITY_LIGHTMODEL_AMBIENT.xyz * albedo;

				UNITY_LIGHT_ATTENUATION(atten,i,i.worldPos);//计算阴影值

				fixed diff = dot(worldNormal,worldLightDir);//计算半兰伯特漫反射系数
				diff = (diff*0.5+0.5)*atten;//和阴影值相乘得到结果  ////atten项可能多余，个人认为需移除

				fixed3 diffuse = _LightColor0.rgb * albedo * tex2D(_Ramp,float2(diff,diff)).rgb;

				fixed spec = dot(worldNormal,worldHalfDir);//计算高光
				fixed w = fwidth(spec) * 2.0; //对高光进行导数，即spec在屏幕空间的变化率，物体离相机越远，w越大，下一行通过smoothstep对（-w，w）范围内进行0~1的插值，平滑描边，尤其是远处物体
				fixed3 specular = _Specular.rgb * lerp(0,1,smoothstep(-w,w,spec + _SpecularScale -1.0)) * step(0.0001,_SpecularScale);//step函数保证当_SpecularScale为0时，specular=0，不产生高光效果
				return fixed4(ambient+diffuse + specular,1.0);

			}
			ENDCG
		}
	}
	Fallback "Diffuse"
}
