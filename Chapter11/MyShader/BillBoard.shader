Shader "Unlit/BillBoard"//广告牌shader-让物体始终面朝摄像机
{
	Properties
	{
		_MainTex ("Texture", 2D) = "white" {}
		_Color ("Color Tint",Color) = (1,1,1,1)
		_VerticalBillboarding ("Vertical Restraints",Range(0,1))=1 //约束垂直方向的程度（0固定法线，1固定向上方向upDir）
	}
	SubShader
	{
		Tags{"RenderType" = "Transparent" "IgnoreProjector" = "True" "Queue" = "Transparent" "DisableBatching" = "True"}
		Pass{
			Tags {"LightMode" = "ForwardBase"}

			ZWrite Off
			Cull Off
			Blend SrcAlpha OneMinusSrcAlpha  //显示透明纹理

			CGPROGRAM
			#include "UnityCG.cginc"
			#pragma vertex vert
			#pragma fragment frag

			sampler2D _MainTex;
			float4 _MainTex_ST;
			fixed4 _Color;
			fixed _VerticalBillboarding;

			struct a2v{
				float4 vertex:POSITION;
				float2 texcoord:TEXCOORD0;
			};
			struct v2f{
				float4 pos:SV_POSITION;
				float2 uv:TEXCOORD0;
			};

			v2f vert(a2v v){
				v2f o;
				///此段代码均在模型空间中进行！
				
				//一些疑问的解答https://chat.deepseek.com/share/9iuees8b8mmagnqa1b
				float3 center = float3(0,0,0); //以模型空间原点为中心,可供选择其他点为原点进行后面的旋转
				float3 viewer = mul(_World2Object,float4(_WorldSpaceCameraPos,1));//将摄像机位置转换到物体空间，获取相机坐标

				float3 normalDir = viewer - center;//获取法向方向（即视线方向）
				normalDir.y = normalDir.y * _VerticalBillboarding; //
				normalDir = normalize(normalDir);			//使用参数控制法线方向固定为视线方向 或 固定在xOz平面内（即后文计算出的新upDir始终为指向上 (0,1,0)  平面只在水平面旋转，Y轴保持垂直

				float3 upDir = abs(normalDir.y)>0.999 ? float3(0,0,1) : float3(0,1,0); //防止原upDir和normalDir重合导致叉乘错误
				float3 rightDir = normalize(cross(upDir,normalDir));//计算右方向
				upDir = normalize(cross(normalDir,rightDir));//重新计算上方向，确保坐标系正交
				//至此得到了所需的三个正交基矢量

				// Use the three vectors to rotate the quad 将原始顶点坐标在新的局部坐标系中重新定位
				float3 centerOffs = v.vertex.xyz -center; // 物体每个顶点坐标相对锚点的偏移量
				float3 localPos = center + rightDir *centerOffs.x +upDir *centerOffs.y+ normalDir *centerOffs.z;
				// 相当于应用了旋转矩阵
				//[ rightDir.x  upDir.x  normalDir.x ]		[centerOffs.x]
				//[ rightDir.y  upDir.y  normalDir.y ]  *	[centerOffs.y]
				//[ rightDir.z  upDir.z  normalDir.z ] 		[centerOffs.z]

				///

				o.pos = mul(UNITY_MATRIX_MVP,float4(localPos ,1)); //将新的模型空间坐标 进行MVP变换
				o.uv = TRANSFORM_TEX(v.texcoord,_MainTex);
				return o;
			}
			 fixed4 frag(v2f i):SV_Target{
				fixed4 c = tex2D(_MainTex,i.uv);
				c.rgb *= _Color.rgb;
				return c; 
			 }

			 ENDCG
			
			
		}
	}
	FallBack "Transparent/VertexLit"
}
