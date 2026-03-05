Shader "Unlit/Chapter5-SimpleShader"
{
	Properties
	{
		_Color ("Color Tint",Color) = (1.0,1.0,1.0,1.0)  //声明一个Color类型的属性，用于颜色拾取来控制颜色
	}
	SubShader 
	{			//没有任何自定义标签和渲染设置
		Pass
		{		//没有任何自定义标签和渲染设置
		CGPROGRAM

		#pragma vertex vert   //编译指令：vert函数包含了顶点着色器代码
		#pragma fragment frag

		fixed4 _Color;//与属性匹配的变量

		struct a2v{
			float4 vertex :POSITION;
			float3 normal :NORMAL;
			float4 texcoord : TEXCOORD0;
		};
		struct v2f{  //存储在顶点着色器与片元着色器间传递的信息
			float4 pos: SV_POSITION; //pos包含裁剪空间中顶点信息
			fixed3 color :COLOR0; //COLOR0语义一般用于存储颜色信息
		};

		v2f vert(a2v v){
			v2f o;
			o.pos = mul(UNITY_MATRIX_MVP , v.vertex);
			o.color = v.normal *0.5 +fixed3(0.5,0.5,0.5);
			return o;
		}
		fixed4 frag(v2f i) :SV_Target {  //fixed4用于存储颜色向量r,g,b,a，值范围在-2.0到2.0之间   SV_Target用于表示像素着色器返回值的输出目标
			fixed3 c = i.color;
			c *= _Color.rgb;  //使用_Color属性来控制颜色
			return fixed4(c,1.0);
		}
		ENDCG
		}

	}
}
