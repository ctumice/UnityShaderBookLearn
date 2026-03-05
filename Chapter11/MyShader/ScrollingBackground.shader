Shader "Unlit/ScrollingBackground"//循环滚动双背景图片
{
	Properties
	{
		_MainTex ("Base Layer(RGB)", 2D) = "white" {}
		_DetailTex ("2nd Layer(RGB)",2D) = "white"{}
		_ScrollX ("BaseLayerScrollSpeed",Float) = 1.0//后层滚动速度
		_Scroll2X ("2ndLayerScrollSpeed",Float) = 1.0
		_Multiplier ("Layer Multipilier",Float) =1//整体亮度调节
	}
	SubShader
	{
		Tags{"RenderType" = "Opaque" "Queue" = "Geomertry"}
		Pass{
			Tags {"LightMode" = "ForwardBase"}
			CGPROGRAM
			#pragma vertex vert
			#pragma fragment frag
			#include "UnityCG.cginc"

			sampler2D _MainTex;//后层图像纹理
			float4 _MainTex_ST;
			sampler2D _DetailTex;//前层图像纹理
			float4 _DetailTex_ST;
			float _ScrollX;
			float _Scroll2X;
			float _Multiplier;

			struct a2v{
				float4 vertex:POSITION;
				float2 texcoord:TEXCOORD0;
			};

			struct v2f{
				float4 pos:SV_POSITION;
				float4 uv:TEXCOORD0;

			};
			v2f vert(a2v v){
				v2f o;
				o.pos = mul(UNITY_MATRIX_MVP,v.vertex);
				o.uv.xy = TRANSFORM_TEX(v.texcoord,_MainTex)+ frac(float2(_ScrollX,0.0)*_Time.y);//frac()取小数  
				o.uv.zw = TRANSFORM_TEX(v.texcoord,_DetailTex)+ frac(float2(_Scroll2X,0.0)*_Time.y);//通过时间改变uv，即图像uv+0~1之间循环变化的值 以达到循环滚动效果
				return o;

			}
			fixed4 frag(v2f i):SV_Target{
				fixed4 firstLayer = tex2D(_MainTex,i.uv.xy);
				fixed4 secondLayer = tex2D(_DetailTex,i.uv.zw);
				fixed4 c = lerp(firstLayer,secondLayer,secondLayer.a);//用前层图像的透明通道混合两个图像纹理
				c.rgb *= _Multiplier;//调节亮度
				return c;

			}

			ENDCG
		}
	}
}
