Shader "Unlit/GlassFraction"//玻璃效果
{
	Properties
	{
		_MainTex ("Main Tex", 2D) = "white" {}
		_BumpMap ("BumpMap",2D) ="bump"{}
		_CubeMap ("CubeMap",Cube) = "_Skybox"{}
		_Distortion("Distortion",Range(0,100)) = 10 //折射时图像扭曲程度
		_RefractAmount("RefractAmount",Range(0.0,1.0)) = 1.0  //折射权重，0为仅反射，1为仅折射

	}
	SubShader
	{
		Tags { "RenderType"="Opaque" "Queue" = "Transparent"}//队列顺序需要在所有不透明物体后渲染，而渲染类型需要不透明因为涉及到摄像机深度

		GrabPass {"_RefractionTex"}//该Pass会抓取屏幕图像并写入名为" "的纹理中，可以在其他Pass中调用该纹理

		Pass{
			CGPROGRAM

			#pragma vertex vert
			#pragma fragment frag

			#include "UnityCG.cginc"

			sampler2D _MainTex;
			float4 _MainTex_ST;
			sampler2D _BumpMap;
			float4 _BumpMap_ST;
			sampler2D _RefractionTex; //使用GrabPass中得到的纹理
			float4 _RefractionTex_TexelSize;//得到纹理的纹素大小，用于采样时对屏幕图像坐标进行偏移
			samplerCUBE _CubeMap;
			float _Distortion;
			float _RefractAmount;//折射与反射的权重

			struct a2v{
				float4 vertex:POSITION;
				float3 normal:NORMAL;
				float4 tangent:TEXCOORD0;
				float2 texcoord:TEXCOORD1;
			};
			struct v2f{
				float4 pos:SV_POSITION;
				float4 scrPos:TEXCOORD0;
				float4 uv:TEXCOORD1;
				float4 TtoW0:TEXCOORD2;
				float4 TtoW1:TEXCOORD3;
				float4 TtoW2:TEXCOORD4;
			};

			v2f vert(a2v v){
				v2f o;
				o.pos = mul(UNITY_MATRIX_MVP,v.vertex);
				o.scrPos = ComputeGrabScreenPos(o.pos);//获取抓取的屏幕图像的采样坐标
				
				//#define TRANSFORM_TEX(tex, name) (tex.xy * name##_ST.xy + name##_ST.zw)
				o.uv.xy = TRANSFORM_TEX(v.texcoord,_MainTex);
				o.uv.zw = TRANSFORM_TEX(v.texcoord,_BumpMap);//将各纹理的偏移和缩放应用在texcoord的uv坐标上，分别存储在新变量uv的xy、zw中

				float3 worldPos = mul(_Object2World,v.vertex);

				//TBN
				fixed3 worldNormal = UnityObjectToWorldNormal(v.normal);
				fixed3 worldTangent = UnityObjectToWorldDir(v.tangent.xyz);
				fixed3 worldBinormal = cross(worldNormal,worldTangent)*v.tangent.w;

				o.TtoW0 = float4(worldTangent.x,worldBinormal.x,worldNormal.x,worldPos.x);
				o.TtoW1 = float4(worldTangent.y,worldBinormal.y,worldNormal.y,worldPos.y);
				o.TtoW2 = float4(worldTangent.z,worldBinormal.z,worldNormal.z,worldPos.z);

				return o;
			}

			fixed4 frag(v2f i):SV_Target{
				float3 worldPos = float3(i.TtoW0.x,i.TtoW0.y,i.TtoW0.z);
				fixed3 worldViewDir = normalize(UnityObjectToWorldDir(worldPos));
				

				fixed3 bump = UnpackNormal(tex2D(_BumpMap,i.uv.zw));//获得切线空间的法线向量

				float2 offset = bump.xy * _Distortion *_RefractionTex_TexelSize.xy;//对屏幕图像采样坐标的偏移量

				i.scrPos.xy = offset*i.scrPos.z + i.scrPos.xy; //对屏幕图像采样坐标进行偏移
				fixed3 refrCol = tex2D(_RefractionTex,i.scrPos.xy/i.scrPos.w).rgb; //采样折射颜色

				//将法向量从切线空间转化到世界空间
				bump = normalize(half3(dot(i.TtoW0.xyz,bump),dot(i.TtoW1.xyz,bump),dot(i.TtoW2.xyz,bump)));

				fixed3 reflDir = reflect(-worldViewDir,bump);//计算反射方向
				fixed4 texColor = tex2D(_MainTex,i.uv.xy);
				fixed3 reflCol = texCUBE(_CubeMap,reflDir).rgb *texColor.rgb;//用反射方向采样cubemap 计算得反射颜色

				fixed3 finalColor = refrCol *_RefractAmount + reflCol *(1-_RefractAmount);

				return fixed4(finalColor,1.0);
			}
			ENDCG

		}
		
		
	}
	FallBack "Diffuse"
}
