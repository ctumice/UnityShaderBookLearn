Shader "Unlit/Bloom"//Bloom效果原理：根据设定的阈值提取出高亮部分存储在_Bloom纹理中，将其高斯模糊后与原图像叠加
{
	Properties
	{
		_MainTex ("Base(RGB)", 2D) = "white" {}
		_Bloom ("Bloom(RGB)",2D) = "black"{}
		_LuminanceThreshold ("LuminanceThreshold",Float) = 0.5 //高亮部分阈值
		_BlurSize("BlurSize",Float) = 1.0
	}
	SubShader
	{
		CGINCLUDE
		#include "UnityCG.cginc"

		sampler2D _MainTex;
		half4 _MainTex_TexelSize;/* x：1.0 / 纹理宽度（一个像素的宽度）
									y：1.0 / 纹理高度（一个像素的高度）或负值表示翻转
									z：纹理宽度
									w：纹理高度
								*/
		sampler2D _Bloom;
		float _LuminanceThreshold;
		float _BlurSize;

		///提取高亮部分，存储至对应脚本中的buffer0中用于后续高斯模糊
		struct v2f{
			float4 pos :SV_POSITION;
			half2 uv:TEXCOORD0;
		};
		v2f vertExtractBright(appdata_img v){
			v2f o;
			o.pos = mul(UNITY_MATRIX_MVP,v.vertex);
			o.uv = v.texcoord;
			return o;
		}
		fixed luminance(fixed4 color){
			return   0.2125 * color.r + 0.7154 * color.g + 0.0721 * color.b; 
		}

		fixed4 fragExtractBright(v2f i):SV_Target{
			fixed4 c = tex2D(_MainTex,i.uv);
			fixed val = clamp(luminance(c)-_LuminanceThreshold ,0.0,1.0);//亮度减去阈值，并映射到[0，1]间作为权重
			return c*val; //原图像乘以权重得到所需的_Bloom图像
		}
		///

		///混合原图像与_Bloom图像所需着色器
		struct v2fBloom {
			float4 pos : SV_POSITION; 
			half4 uv : TEXCOORD0;
		};
		
		v2fBloom vertBloom(appdata_img v) {
			v2fBloom o;
			
			o.pos = mul (UNITY_MATRIX_MVP, v.vertex);
			o.uv.xy = v.texcoord;		
			o.uv.zw = v.texcoord;
			//两张图分别存储uv 避免多Pass出现不同平台兼容性问题
			#if UNITY_UV_STARTS_AT_TOP		//若多次调用Blit发生了纹理翻转，则调整uv
			if (_MainTex_TexelSize.y < 0.0)
				o.uv.w = 1.0 - o.uv.w;
			#endif
				        	
			return o; 
		}		
		fixed4 fragBloom(v2fBloom i):SV_Target{//混合两图像
			return tex2D(_MainTex,i.uv.xy) + tex2D (_Bloom,i.uv.zw);
		}
		ENDCG
		///


		
		ZTest Always Cull Off ZWrite Off

		//第一个Pass 提取_Bloom图像（_Bloom图像的存储在对应的脚本中）
		Pass{
			CGPROGRAM
			#pragma vertex vertExtractBright
			#pragma fragment fragExtractBright

			ENDCG
		}
		
		//第2、3Pass 对_Bloom进行高斯模糊，调用高斯模糊shader中的Pass
		UsePass "Unlit/GaussianBlur/GAUSSIAN_BLUR_VERTICAL"
		UsePass "Unlit/GaussianBlur/GAUSSIAN_BLUR_HORIZONTAL"

		//第4个Pass 混合图像
		Pass{
			CGPROGRAM
			#pragma vertex vertBloom
			#pragma fragment fragBloom
			ENDCG
		}
		
	}
	FallBack Off
}
