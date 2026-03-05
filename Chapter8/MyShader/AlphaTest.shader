Shader "Unlit/AlphaTest"
{
	Properties{
		_Color("Main Tint",Color) = (1,1,1,1)
		_MainTex ("Main Tex",2D) = "white"{}
		_Cutoff ("Alpha Cutoff",Range(0,1)) = 0.5//调用clip进行透明度测试使用的透明度判断条件

}
	SubShader{
		Tags {"Queue" = "AlphaTest""IgnoreProjector" = "True" "RenderType" = "TransparentCutout"}

		//Cull Off //Cull Off 关闭背面剔除; Cull Back 剔除背面（Unity默认剔除模式）; Cull Front 剔除正面

		//"Queue" = "AlphaTest" 将渲染队列标签设置为AlphaTest
		//"IgnoreProjector" = "True" 表面该shader不会受到投影器(Projectors)的影响
		//RenderType将该shader归入到提前定义的组TransparentCutout，以指明该shader使用了透明度测试
		Pass {
			Tags {"LightMode" = "ForwardBase"}//定义正确的Lightmode才能正确获取到内置光照变量如_LightColor0
			CGPROGRAM

			#pragma vertex vert
			#pragma fragment frag
			#include "Lighting.cginc"

			fixed4 _Color;
			sampler2D _MainTex;
			float4 _MainTex_ST;
			fixed _Cutoff;

			struct a2v{
				float4 vertex :POSITION;
				float3 normal :NORMAL;
				float4 texcoord :TEXCOORD0;
			};
			struct v2f{
				float4 pos :SV_POSITION;
				float3 worldNormal : TEXCOORD0;
				float3 worldPos : TEXCOORD1;
				float2 uv:TEXCOORD2;
			};

			v2f vert(a2v v){
				v2f o;
				o.pos = mul(UNITY_MATRIX_MVP,v.vertex);

				o.worldNormal = UnityObjectToWorldNormal(v.normal);

				o.worldPos = mul(_Object2World,v.vertex).xyz;

				o.uv = TRANSFORM_TEX(v.texcoord,_MainTex);
				//equals to o.uv = v.texcoord.xy * _MainTex_ST.xy + _MainTex_ST.zw;
				return o;
			}
			fixed4 frag(v2f i):SV_Target{
				fixed3 worldNormal = normalize(i.worldNormal);
				fixed3 worldLightDir = normalize(UnityWorldSpaceLightDir(i.worldPos));

				fixed4 texColor = tex2D(_MainTex,i.uv);

				clip (texColor.a - _Cutoff );
				// Equal to 
//				if ((texColor.a - _Cutoff) < 0.0) {
//					discard; //舍弃该片元
//				}

				fixed3 albedo = texColor.rgb *_Color.rgb;
				fixed3 ambient = UNITY_LIGHTMODEL_AMBIENT *albedo;
				fixed3 diffuse = _LightColor0.rgb *albedo *max(0,dot(worldNormal,worldLightDir));

				return fixed4 (ambient+diffuse,1.0);
				
			}
			ENDCG
		}
	}
	Fallback "Transparent/Cutout/VertexLit"
}
