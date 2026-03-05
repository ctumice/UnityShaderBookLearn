Shader "Unity Shaders Book/Chapter 8/Blend Operations 1" {
	Properties {
		_Color ("Color Tint", Color) = (1, 1, 1, 1)
		_MainTex ("Main Tex", 2D) = "white" {}
		_AlphaScale ("Alpha Scale", Range(0, 1)) = 1
	}
	SubShader {
		Tags {"Queue"="Transparent" "IgnoreProjector"="True" "RenderType"="Transparent"}
		
		Pass {
			Tags { "LightMode"="ForwardBase" }
			
			ZWrite Off
			
//			// Normal
//			Blend SrcAlpha OneMinusSrcAlpha
//			
//			// Soft Additive //柔性叠加，即 混合色 = (1-DstColor) * SrcColor + DstColor 目标颜色越亮，原颜色的影响越小。这个混合模式最常见的应用是 模拟发光/高光效果，尤其是在已经渲染好的场景上，如叠加光晕，在亮处周围暗部叠加光晕颜色，而在发光部分减少光晕叠加
//			Blend OneMinusDstColor One
//			
//			// Multiply   //正片叠底，即混合色 = DstColor(作为系数) * SrcColor + 0 * DstColor
			Blend DstColor Zero
//			
//			// 2x Multiply
//			Blend DstColor SrcColor
//			
//			// Darken
//			BlendOp Min   //调整混合操作为取原颜色与目标颜色的小值，下一行的混合因子不再起作用（因为是二选一）
//			Blend One One	// When using Min operation, these factors are ignored
//			
//			//  Lighten
//			BlendOp Max
//			Blend One One // When using Max operation, these factors are ignored
//			
//			// Screen	//滤色 让混合结果亮于两个混合色	混合色 = (1-DstColor) * SrcColor + DstColor
//			Blend OneMinusDstColor One
			// Or		//混合色 =  SrcColor + (1-SrcColor) * DstColor
//			Blend One OneMinusSrcColor
//			
//			// Linear Dodge  //线性减淡
			Blend One One
			
			CGPROGRAM
			
			#pragma vertex vert
			#pragma fragment frag
			
			#include "Lighting.cginc"
			
			fixed4 _Color;
			sampler2D _MainTex;
			float4 _MainTex_ST;
			fixed _AlphaScale;
			
			struct a2v {
				float4 vertex : POSITION;
				float3 normal : NORMAL;
				float4 texcoord : TEXCOORD0;
			};
			
			struct v2f {
				float4 pos : SV_POSITION;
				float2 uv : TEXCOORD0;
			};
			
			v2f vert(a2v v) {
			 	v2f o;
			 	o.pos = mul(UNITY_MATRIX_MVP, v.vertex);

			 	o.uv = TRANSFORM_TEX(v.texcoord, _MainTex);
			 	
			 	return o;
			}
			
			fixed4 frag(v2f i) : SV_Target {				
				fixed4 texColor = tex2D(_MainTex, i.uv);
			 	
				return fixed4(texColor.rgb * _Color.rgb, texColor.a * _AlphaScale);
			}
			
			ENDCG
		}
	} 
	FallBack "Transparent/VertexLit"
}
