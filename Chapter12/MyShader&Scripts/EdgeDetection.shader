Shader "Unlit/EdgeDetection"//边缘检测实现后处理描边
{
	Properties
	{
		_MainTex ("Texture", 2D) = "white" {}
		_EdgeOnly("EdgeOnly",Float) = 1.0
		_EdgeColor ("EdgeColor",Color) =(0,0,0,1)
		_BackgroundColor("BackgoundColor",Color) = (1,1,1,1)

	}
	SubShader
	{
		Pass{
			ZTest Always ZWrite Off Cull Off
			CGPROGRAM
			#pragma vertex vert
			#pragma fragment fragSoblel
			#include "UnityCG.cginc"

			sampler2D _MainTex;
			uniform half4 _MainTex_TexelSize;//提供纹理的纹素大小
			fixed _EdgeOnly;
			fixed4 _EdgeColor;
			fixed4 _BackgroundColor;

			struct v2f{
				float4 pos: SV_POSITION;
				half2 uv[9]:TEXCOORD0;
			};
			v2f vert(appdata_img v){
				v2f o;
				o.pos = mul(UNITY_MATRIX_MVP,v.vertex);

				half2 uv = v.texcoord;  
				//定义uv数组存储当前顶点与周围的九个采样坐标位置  
				o.uv[0] = uv + _MainTex_TexelSize.xy * half2(-1,-1);
				o.uv[1] = uv + _MainTex_TexelSize.xy * half2(0,-1);
				o.uv[2] = uv + _MainTex_TexelSize.xy * half2(1,-1);
				o.uv[3] = uv + _MainTex_TexelSize.xy * half2(-1,0);
				o.uv[4] = uv + _MainTex_TexelSize.xy * half2(0,0);
				o.uv[5] = uv + _MainTex_TexelSize.xy * half2(1,0);
				o.uv[6] = uv + _MainTex_TexelSize.xy * half2(-1,1);
				o.uv[7] = uv + _MainTex_TexelSize.xy * half2(0,1);
				o.uv[8] = uv + _MainTex_TexelSize.xy * half2(1,1);
				
				return o;
			}

			fixed luminance (fixed4 color){ //将RGB图像转化为灰度亮度图，便于边缘检测
				return  0.2125 * color.r + 0.7154 * color.g + 0.0721 * color.b; 
			}
			//关于亮度检测边缘的局限性和解决办法：https://chat.deepseek.com/share/3a3zuqgqsntt1qbd88

			half Sobel(v2f i){
				const half Gx[9] = {-1,0,1,   //对水平变化敏感的算子
									-2,0,2,
									-1,0,1};
				const half Gy[9] = {-1,-2,-1,	//对竖直变化敏感的算子
									0,0,0,
									1,2,1};
				half texColor;
				half edgeX =0;
				half edgeY =0;
				for (int it = 0;it<9; it++){		//对3x3区域进行卷积计算
					texColor = luminance(tex2D(_MainTex,i.uv[it]));
					edgeX += texColor * Gx[it];
					edgeY += texColor * Gy[it];
				}
				half edge = 1- abs(edgeX) - abs(edgeY); //edge值越小，表示梯度越大（边缘越明显）
				return edge;

			}

			fixed4 fragSoblel (v2f i):SV_Target{//片元着色器
				half edge = Sobel(i);//调用Sobel函数计算当前像素的梯度

				fixed4 withEdgeColor = lerp(_EdgeColor,tex2D(_MainTex,i.uv[4]),edge);//有图片的描边图
				fixed4 onlyEdgeColor = lerp(_EdgeColor,_BackgroundColor,edge);//纯色背景的描边图

				return  lerp(withEdgeColor,onlyEdgeColor,_EdgeOnly);//插值合成最终描边图

			}

			ENDCG
			


		}
	}
	Fallback Off
}
