Shader "Unlit/ImageSequenceAnimation"//序列帧动画
{
	Properties
	{
		_Color ("Color Tint",Color) = (1,1,1,1)
		_MainTex ("Texture", 2D) = "white" {}
		_HorizontalAmount ("HorizonalAmount",Float) = 4 //水平方向子图像个数
		_VerticalAmount ("VerticalAmount",Float) = 4	//竖直方向子图像个数
		_Speed("Speed",Range(1,100))=30

	}
	SubShader
	{
		Tags{"RenderType" = "Transparent" "Queue" = "Transparent" "IgnoreProjector" = "True"} //渲染为半透明物体

		Pass{
			Tags {"LightMode" = "ForwardBase"}
			
			ZWrite Off
			Blend SrcAlpha OneMinusSrcAlpha	//渲染为半透明物体

			CGPROGRAM
			
			#pragma vertex vert
			#pragma fragment frag
			#include "UnityCG.cginc"

			fixed4 _Color;
			sampler2D _MainTex;
			float4 _MainTex_ST;
			float _HorizontalAmount;
			float _VerticalAmount;
			float _Speed;

			struct a2v{
				float4 vertex :POSITION;
				float2 texcoord:TEXCOORD0;
			};
			struct v2f{
				float4 pos:SV_POSITION;
				float2 uv:TEXCOORD0;
			};

			v2f vert(a2v v){
				v2f o;
				o.pos = mul(UNITY_MATRIX_MVP,v.vertex);
				o.uv = TRANSFORM_TEX(v.texcoord,_MainTex);//获取_MainTex的采样坐标，存储到uv中
				return o;
			}
			fixed4 frag(v2f i):SV_Target{
				float time = floor(_Time.y * _Speed); //内置变量_Time中y分量为t本身
				float row = floor(time/_HorizontalAmount);
				float column = time - row * _HorizontalAmount;
				//计算此时所取的子图像在图像中的uv范围
				//half2 uv = float2(i.uv.x /_HorizontalAmount, i.uv.y / _VerticalAmount); //将uv缩放为单个子图像的范围
				//uv.x += column / _HorizontalAmount;//根据索引移动范围到目标子图像
				//uv.y -= row / _VerticalAmount;//注意uv的v轴方向和列索引顺序方向相反，要加负号
				//合并除法即：
				half2 uv = i.uv + half2(column,-row);
				uv.x /= _HorizontalAmount;
				uv.y /= _VerticalAmount;

				fixed4 c= tex2D(_MainTex,uv);//采样目标子图像
				c.rgb *= _Color.rgb;
				return c;

			}


			ENDCG
		}
		
	}
	FallBack "Transparent/VertexLit"
}
