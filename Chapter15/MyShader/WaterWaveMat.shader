Shader "Unlit/WaterWaveMat" //水波效果
{
	Properties
	{	
		_Color("MainColor",Color)= (1,1,1,1)
		_MainTex ("Base(2D)", 2D) = "white" {}
		_WaveMap("WaveMap",2D) = "bump"{}
		_CubeMap("CubeMap",Cube) = "_Skybox"{}
		_WaveXSpeed("WaveXSpeed",Range(-0.1,0.1)) = 0.01
		_WaveYSpeed("WaveYSpeed",Range(-0.1,0.1)) = 0.01
		_Distortion("Distortion",Range(0,100)) = 10
	}
	SubShader
	{
		Tags { "RenderType"="Opaque" "Queue" = "Transparent"}//队列设置为透明，在所有不透明物体渲染完后渲染，注意不是该物体透明
		GrabPass{"_RefractionTex"} //抓取屏幕图像，用于折射效果

		Pass{
			Tags {"LightMode" = "ForwardBase"}
			CGPROGRAM
			#include "UnityCG.cginc"
			#include "Lighting.cginc"

			#pragma multi_compile_fwdbase
			#pragma vertex vert 
			#pragma fragment frag 

			fixed4 _Color;
			sampler2D _MainTex;
			float4 _MainTex_ST;
			sampler2D _WaveMap;//在Unity中提前将灰度噪波图选择为法线贴图并勾选Create from Greyscale生成法线贴图，创造水波效果
			float4 _WaveMap_ST;
			samplerCUBE _CubeMap;
			fixed _WaveXSpeed;
			fixed _WaveYSpeed;
			fixed _Distortion;
			sampler2D _RefractionTex;
			float4 _RefractionTex_TexelSize;

			struct a2v{
				float4 vertex:POSITION;
				float3 normal:NORMAL;
				float4 tangent:TANGENT;
				float4 texcoord:TEXCOORD0;
			};
			struct v2f{
				float4 pos:SV_POSITION;
				float4 uv:TEXCOORD0;
				float4 scrPos:TEXCOORD1;
				//使用三个float4，xyz存TBN矩阵，w分量存worldPos(节省变量)
				float4 TtoW0:TEXCOORD2;
				float4 TtoW1:TEXCOORD3;
				float4 TtoW2:TEXCOORD4;
			};

			v2f vert(a2v v){
				v2f o;
				o.pos = mul(UNITY_MATRIX_MVP,v.vertex);
				o.scrPos = ComputeGrabScreenPos(o.pos);//计算屏幕抓取坐标，输入裁剪空间坐标o.pos，转换为用于采样的齐次坐标，会处理不同平台的差异

				o.uv.xy = TRANSFORM_TEX(v.texcoord,_MainTex);
				o.uv.zw = TRANSFORM_TEX(v.texcoord,_WaveMap);

				float3 worldPos = mul(_Object2World,v.vertex).xyz;
				//构建TBN矩阵，用于将坐标从切线空间转换到世界空间，其存储了切线空间基向量TBN的世界空间坐标
				fixed3 worldNormal = UnityObjectToWorldNormal(v.normal);
				// 对于向量，模型可能有非均匀缩放（x,y,z缩放不同）
				// 故法线方向需要特殊处理
				// UnityObjectToWorldNormal() 内部已经处理了：
				// 如果是均匀缩放：直接应用旋转部分
				// 如果是非均匀缩放：使用逆转置矩阵
				fixed3 worldTangent = UnityObjectToWorldDir(v.tangent.xyz);
				fixed3 worldBinormal = cross(worldNormal,worldTangent) * v.tangent.w;

				o.TtoW0 = float4(worldTangent.x,worldBinormal.x,worldNormal.x,worldPos.x);
				o.TtoW1 = float4(worldTangent.y,worldBinormal.y,worldNormal.y,worldPos.y);
				o.TtoW2 = float4(worldTangent.z,worldBinormal.z,worldNormal.z,worldPos.z);
				return o;
			}
			fixed4 frag(v2f i):SV_Target{
				float3 worldPos = float3(i.TtoW0.w,i.TtoW1.w,i.TtoW2.w);
				fixed3 viewDir = normalize(UnityWorldSpaceViewDir(worldPos));
				float2 speed  =_Time.y * float2(_WaveXSpeed,_WaveYSpeed);// 通过时间控制法线贴图的UV偏移，产生动态波纹效果

				 // 采样两次法线贴图并混合，增加波纹复杂度 此时bump为切向空间
				fixed3 bump1 = UnpackNormal(tex2D(_WaveMap,i.uv.zw + speed)).rgb;
				fixed3 bump2 = UnpackNormal(tex2D(_WaveMap,i.uv.zw -speed)).rgb;
				fixed3 bump = normalize(bump1+bump2);

				///折射部分计算
				float2 offset = bump.xy * _Distortion * _RefractionTex_TexelSize.xy;//计算偏移度，bump确定偏移方向， _Distortion控制偏移程度，_RefractionTex_TexelSize.xy为一个像素在uv中占的大小，作为单位保证分辨率无关性与可控
				i.scrPos.xy = offset * i.scrPos.z + i.scrPos.xy;//应用偏移到屏幕坐标：
                // i.scrPos.z是深度值，用于控制偏移强度（近大远小的透视效果）
				fixed3 refrColor = tex2D(_RefractionTex,i.scrPos.xy/i.scrPos.w).rgb;//采样折射颜色。i.scrPos.xy / i.scrPos.w: 齐次除法，将齐次坐标转换为归一化UV坐标

				///反射部分计算
				//将法线由切线空间转换到世界空间，用于反射相关计算
				bump = normalize(half3(dot(i.TtoW0.xyz,bump),dot(i.TtoW1.xyz,bump),dot(i.TtoW2.xyz,bump)));
				fixed4 texColor = tex2D(_MainTex,i.uv.xy);
				fixed3 reflDir = reflect(-viewDir,bump);
				fixed3 reflColor = texCUBE(_CubeMap,reflDir).rgb ;// 使用反射向量采样立方体贴图（天空盒）

				fixed fresnel = pow(1-saturate(dot(viewDir,bump)),4);//菲尼尔因子

				fixed3 finalColor = reflColor * fresnel + refrColor * (1-fresnel);//菲涅尔效应：视线与法线夹角越大，反射越强；
				return fixed4(finalColor,1.0);
				
		}
		ENDCG


	
		
		}
	}
	Fallback "Diffuse"
}
