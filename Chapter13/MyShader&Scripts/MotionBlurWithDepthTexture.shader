Shader "Unlit/MotionBlurWithDepthTexture"//使用深度纹理，通过逆矩阵重建像素在世界空间中的位置，通过位置变化速度进行运动模糊   局限性：仅可用于摄像机运动情形。相机静止，物体运动不会产生模糊效果
{
	Properties
	{
		_MainTex ("Base(RGB)", 2D) = "white" {}
		_BlurSize ("BlurSize",Float) = 1.0
	}
	SubShader
	{	
		CGINCLUDE

		#include "UnityCG.cginc"
		sampler2D _MainTex;
		half4 _MainTex_TexelSize;
		sampler2D _CameraDepthTexture;
		float4x4 _CurrentViewProjectionInverseMatrix;//当前帧的V*P矩阵的逆
		float4x4 _PreviousViewProjectionMatrix;//上一帧的V*P矩阵   ///Properties不存在矩阵类型的变量，故未声明，但仍可用脚本传递数值
		half _BlurSize;
		
		struct v2f{
			float4 pos:SV_POSITION;
			half2 uv:TEXCOORD0;
			half2 uv_depth:TEXCOORD1; //深度图的uv
		};
		v2f vert (appdata_img v){
			v2f o;
			o.pos = mul(UNITY_MATRIX_MVP,v.vertex);
			o.uv = v.texcoord;
			o.uv_depth = v.texcoord;

			#if UNITY_UV_STARTS_AT_TOP //处理多平台翻转图像的问题
			if(_MainTex_TexelSize.y <0){
				o.uv_depth.y = 1-o.uv_depth.y;}
			#endif
			return o;
		}
		fixed4 frag (v2f i):SV_Target{
			float d =SAMPLE_DEPTH_TEXTURE(_CameraDepthTexture,i.uv_depth); //采样深度纹理的深度值【tex2D也可，该宏处理了多平台问题】
			float4 H = float4(i.uv.x * 2 - 1, i.uv.y * 2 - 1, d * 2 - 1, 1); //构造NDC坐标空间[-1,1]，xy用uv映射，z用深度值d映射
			float4 D = mul(_CurrentViewProjectionInverseMatrix,H);//乘V*P矩阵的逆
			float4 worldPos = D/D.w;//透视除法					//最终将NDC空间坐标通过变换到世界空间
			
			float4 currentPos = H;  //当前帧在NDC空间的坐标
			float4 previousPos = mul(_PreviousViewProjectionMatrix,worldPos); //用上一帧的V*P矩阵乘以当前帧的世界空间坐标
			previousPos /= previousPos.w;//应用透视除法  //最终得到前一帧在NDC空间中的坐标

			float2 velocity = (currentPos.xy - previousPos.xy)/2.0f;  //计算运动速度
			float2 uv = i.uv;
			///根据运动速度*模糊权重对uv进行偏移，采样邻域颜色累加取平均得到结果
			float4 c = tex2D(_MainTex,uv);  
			uv+= velocity *_BlurSize;  
			for(int it = 1 ;it<3; it++,uv+=velocity*_BlurSize){
				float4 currentColor = tex2D(_MainTex,uv);
				c +=currentColor;
			}
			c/=3;
			///
			return fixed4(c.rgb,1.0);
		}
		ENDCG
		
		Pass{
		ZTest Always Cull Off ZWrite Off
		CGPROGRAM

		#pragma vertex vert
		#pragma fragment frag

		ENDCG
		}
	}
	Fallback Off
}
