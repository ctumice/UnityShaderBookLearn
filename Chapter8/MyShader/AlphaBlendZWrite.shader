Shader "Unlit/AlphaBlendZWrite"
{
	Properties{
		_Color ("Color Tint",Color) = (1,1,1,1)
		_MainTex ("Main Tex",2D) = "white"{}
		_AlphaScale ("Alpha Scale",Range(0,1)) = 1//透明纹理的影响系数，即控制整体透明度
	}

	SubShader{
		Tags {"Queue" = "Transparent""IgnoreProjector" = "True" "RenderType" = "Transparent"}
		//"Queue" = "Transparent" 将渲染队列标签设置为Transparent
		//"IgnoreProjector" = "True" 表面该shader不会受到投影器(Projectors)的影响
		//RenderType将该shader归入到提前定义的组Transparent，以指明该shader使用了透明度混合
		Pass{
			ZWrite On	//写入深度缓存
			
			
			ColorMask 0 //ColorMask 0表示该Pass不写入任何颜色通道，即不会输出任何颜色
		}
		
		
		Pass {
			Tags {"LightMode" = "ForwardBase"}//定义正确的Lightmode才能正确获取到内置光照变量如_LightColor0
			
			//疑问 Cull Off  //写入深度缓存方法加上双面渲染会不正确，应该使用双Pass分别渲染正背面  AI解释：深度冲突 核心问题：第一个Pass（深度预通道）写入的深度值，与第二个Pass（颜色渲染）的片元深度值完全相同，导致深度测试ZTest LEqual（默认值）无法稳定通过。当渲染双面时，模型的正面和背面会同时写入深度缓冲，后渲染的面会被先写入的深度值 “遮挡”（因为深度测试默认是LessEqual，即新像素深度≥已有深度时会被丢弃）
			
			ZWrite Off						//关闭深度写入！
			//由于阴影判断需要深度值，所以该shader不会投射阴影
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
				
				//与AlphaTest代码相比移除了深度测试的clip代码
				
				fixed3 albedo = texColor.rgb *_Color.rgb;
				fixed3 ambient = UNITY_LIGHTMODEL_AMBIENT *albedo;
				fixed3 diffuse = _LightColor0.rgb *albedo *max(0,dot(worldNormal,worldLightDir));

				return fixed4 (ambient+diffuse,texColor.a * _AlphaScale);//纹理透明通道(a通道)乘影响系数
				
			}
			ENDCG
		}
	}
	Fallback "Diffuse"
}
