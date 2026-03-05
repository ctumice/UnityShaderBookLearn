Shader "Unlit/Mirror"//镜子材质，需要一个摄像机与渲染纹理（Render Texture）来获取画面并绘制在渲染纹理上（将摄像机的目标纹理指定为渲染纹理）
{
	Properties
	{
		_MainTex ("Main Tex", 2D) = "white" {} //将渲染纹理指定于此
	}
	SubShader
	{
		Tags { "RenderType"="Opaque" "Queue" = "Geometry" } 
	

		Pass
		{
			CGPROGRAM
			#pragma vertex vert
			#pragma fragment frag
			
			sampler2D _MainTex;

			struct a2v{
				float4 vertex:POSITION;
				float3 texcoord:TEXCOORD0;

			};
			struct v2f{
				float4 pos :SV_POSITION;
				float2 uv:TEXCOORD0;

			};
			v2f vert(a2v v){
				v2f o;
				o.pos = mul(UNITY_MATRIX_MVP,v.vertex);
				o.uv = v.texcoord;
				o.uv.x = 1-o.uv.x;//翻转画面以达到正确镜像效果（需要时）

				return o;
			}
			fixed4 frag(v2f i):SV_Target{
				return tex2D(_MainTex,i.uv);
			}
			
			
			ENDCG
		}
	}
	Fallback Off
}
