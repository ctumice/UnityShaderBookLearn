Shader "Unlit/MotionBlur"
{
	Properties
	{
		_MainTex ("Base(RGB)", 2D) = "white" {}
		_BlurAmount ("BlurAmount",Float) = 1.0

	}
	SubShader
	{
		CGINCLUDE
		#include "UnityCG.cginc"
	
		sampler2D _MainTex;
		fixed _BlurAmount;

		struct v2f{
			float4 pos:SV_POSITION;
			half2 uv:TEXCOORD0;
		};

		v2f vert(appdata_img v){
			v2f o;
			o.pos = mul(UNITY_MATRIX_MVP,v.vertex);
			o.uv = v.texcoord;
			return o;
		}
		fixed4 fragRGB(v2f i):SV_Target{ //用于混合RGB通道，模糊系数为A通道，作为图像叠加的权重
			return fixed4(tex2D(_MainTex,i.uv).rgb,_BlurAmount);
		}
		fixed4 fragA(v2f i):SV_Target{  //用于混合A通道，维持原图像的透明度信息不被修改为模糊系数
			return fixed4(tex2D(_MainTex,i.uv));
		}


		ENDCG

		ZTest Always  Cull Off  ZWrite Off
		Pass{
			Blend SrcAlpha OneMinusSrcAlpha  //依照A通道权重叠加图像
			ColorMask RGB  // 颜色掩码：只处理RGB通道，不处理Alpha通道
			CGPROGRAM
			#pragma vertex vert
			#pragma fragment fragRGB  //依照A通道权重叠加图像
			ENDCG
		}
		Pass{
			Blend One Zero  //仅传递原图像的透明度信息
			ColorMask A  //仅处理A通道
			CGPROGRAM
			#pragma vertex vert
			#pragma fragment fragA  
			ENDCG
		}
	}
	FallBack Off
}