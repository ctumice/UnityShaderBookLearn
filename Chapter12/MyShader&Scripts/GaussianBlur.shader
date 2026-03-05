Shader "Unlit/GaussianBlur"//高斯模糊
{
	Properties
	{
		_MainTex ("Texture", 2D) = "white" {}
		_BlurSize("BlurSize",Float) = 1.0
	}
	SubShader
	{
		CGINCLUDE  //当存在两个Pass包含相同着色器代码时可使用，避免重复编写

		#include "UnityCG.cginc"

		sampler2D _MainTex;
		half4 _MainTex_TexelSize;
		float _BlurSize;

		struct v2f{
			float4 pos:SV_POSITION;
			half2 uv[5]:TEXCOORD0;
		};

		v2f vertBlurVertical(appdata_img v){//垂直方向顶点着色器
			v2f o;
			o.pos = mul(UNITY_MATRIX_MVP,v.vertex);

			half2 uv = v.texcoord;
			//垂直大小为5的高斯核，存储各个uv坐标,0为当前顶点坐标，其余对称左右排列
			o.uv[0] = uv;
			o.uv[1] = uv + float2(0.0,_MainTex_TexelSize.y * 1.0) * _BlurSize;//使用_BlurSize控制采样距离，距离越大，模糊程度越高，而采样数不受影响(_BlurSize在同名.cs文件中由blurSpread传递)
			o.uv[2] = uv - float2(0.0,_MainTex_TexelSize.y * 1.0) * _BlurSize;
			o.uv[3] = uv + float2(0.0,_MainTex_TexelSize.y * 2.0) * _BlurSize;
			o.uv[4] = uv - float2(0.0,_MainTex_TexelSize.y * 2.0) * _BlurSize;

			return o;
		}
		v2f vertBlurHorizontal(appdata_img v){//水平方向顶点着色器
			v2f o;
			o.pos = mul(UNITY_MATRIX_MVP,v.vertex);
			half2 uv = v.texcoord;

			o.uv[0] = uv;
			o.uv[1] = uv + float2(_MainTex_TexelSize.x * 1.0,0.0) * _BlurSize;
			o.uv[2] = uv - float2(_MainTex_TexelSize.x * 1.0,0.0) * _BlurSize;
			o.uv[3] = uv + float2(_MainTex_TexelSize.x * 2.0,0.0) * _BlurSize;
			o.uv[4] = uv - float2(_MainTex_TexelSize.x * 2.0,0.0) * _BlurSize;

			return o;
		}

		fixed4 fragBlur(v2f i):SV_Target{//均使用同一片元着色器
			float weight[3] = {0.4026, 0.2442, 0.0545};//各核的权重，因为对称性所以只存三个值 [2][1][0][1][2]

			fixed3 sum = tex2D(_MainTex,i.uv[0]).rgb *weight[0];//记录顶点的颜色权重  [0]
			//遍历余下uv和weight，注意weight左右对称 第一遍两个[1],第二遍遍历两个[2]
			for(int it = 1;it<3;it++){
				sum += tex2D(_MainTex,i.uv[it*2-1]) * weight[it];
				sum += tex2D(_MainTex,i.uv[it*2]) * weight[it];
			}

			return fixed4(sum,1.0);
		}

		ENDCG

		ZTest Always ZWrite Off Cull Off

		Pass{
			NAME "GAUSSIAN_BLUR_VERTICAL" //定义Pass名字以便在其他shader中直接调用该Pass
			CGPROGRAM

			#pragma vertex vertBlurVertical
			#pragma fragment fragBlur

			ENDCG
		}
		Pass{
			NAME "GAUSSIAN_BLUR_HORIZONTAL"
			CGPROGRAM

			#pragma vertex vertBlurHorizontal
			#pragma fragment fragBlur

			ENDCG
		}
	
	
	}
	FallBack "Diffuse"
}
