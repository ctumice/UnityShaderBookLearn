Shader "Unlit/Dissovle"//燃烧消融效果   因为使用了透明度测试clip()，需要额外定义一个用于投射阴影的pass以投射正确的阴影
{
	Properties
	{
		_BurnAmount("BurnAmount",Range(0.0,1.0)) = 0.0
		_LineWidth("BurnLineWidth",Range(0.0,0.2)) = 0.1
		_MainTex("Base(2D)",2D) = "white"{}
		_BumpMap("NormalMap",2D) = "bump"{}
		_BurnFirstColor("FirstColor",Color)=(1,0,0,1)
		_BurnSecondColor("SecondColor",Color) = (1,0,0,1)
		_BurnMap("BurnMap",2D) ="white"{}
		_TileFactor("Tile Factor",Float) = 1.0
	}
	SubShader
	{
		Tags { "RenderType"="Opaque" "Queue" = "Geometry"}
	
		Pass
		{
		Tags{"LightMode" = "ForwardBase"}
		
		Cull Off//为了消散时能够显示模型内部，需要渲染模型双面
			
		CGPROGRAM

		#include "UnityCG.cginc"
		#include "Lighting.cginc"
		#include "AutoLight.cginc"

		#pragma multi_compile_fwdbase
		#pragma vertex vert
		#pragma fragment frag 

		fixed _BurnAmount;
		fixed _LineWidth;
		sampler2D _MainTex;
		sampler2D _BumpMap;
		fixed4 _BurnFirstColor;
		fixed4 _BurnSecondColor;
		sampler2D _BurnMap;

		float4 _MainTex_ST;
		float4 _BumpMap_ST;
		float4 _BurnMap_ST;
		float  _TileFactor;


		struct a2v{
			float4 vertex:POSITION;
			float3 normal:NORMAL;
			float4 tangent:TANGENT;
			float4 texcoord:TEXCOORD0;
		};
		struct v2f{
			float4 pos:SV_POSITION;
			float2 uvMainTex:TEXCOORD0;
			float2 uvBumpMap:TEXCOORD1;
			float2 uvBurnMap:TEXCOORD2;
			float3 lightDir:TEXCOORD3;
			float3 worldPos:TEXCOORD4;
			SHADOW_COORDS(5)
		};

		v2f vert(a2v v){
			v2f o;
			o.pos = mul(UNITY_MATRIX_MVP,v.vertex);

			o.uvMainTex = TRANSFORM_TEX(v.texcoord,_MainTex);
			o.uvBumpMap = TRANSFORM_TEX(v.texcoord,_BumpMap);
			o.uvBurnMap = TRANSFORM_TEX(v.texcoord,_BurnMap)* _TileFactor;

			TANGENT_SPACE_ROTATION;
			o.lightDir = mul(rotation,ObjSpaceLightDir(v.vertex)).xyz;//将光照向量转换到切线空间

			o.worldPos = mul(_Object2World,v.vertex).xyz;
			TRANSFER_SHADOW(o);
			return o;
		}

		fixed4 frag(v2f i):SV_Target{
			fixed3 burn = tex2D(_BurnMap,i.uvBurnMap).rgb; //采样燃烧遮罩图
			clip(burn.r - _BurnAmount);	//clip内值<0的被丢弃，即变透明

			///正常区域的计算
			float3 tangentLightDir = normalize(i.lightDir);
			fixed3 tangentNormal = UnpackNormal(tex2D(_BumpMap,i.uvBumpMap));
			fixed3 albedo = tex2D(_MainTex,i.uvMainTex).rgb;
			fixed3 ambient = UNITY_LIGHTMODEL_AMBIENT.rgb * albedo;
			fixed3 diffuse = _LightColor0.rgb * albedo * max(0,dot(tangentLightDir,tangentNormal));

			fixed t= 1- smoothstep(0.0,_LineWidth,burn.r -_BurnAmount);//smoothstep(a,b,x):x<a?return 0;x>b?return 1:a<x<b? return 0~1：和step()相比起到平滑燃烧边缘作用
			//t=1，消融处；t=0，正常区域 ；0-1烧焦效果区域
			fixed3 burnColor = lerp(_BurnFirstColor,_BurnSecondColor,t);//根据t线性混合两种燃烧颜色
			burnColor = pow(burnColor,5);

			UNITY_LIGHT_ATTENUATION(atten,i,i.worldPos);
			fixed3 finalColor = lerp(ambient+diffuse*atten,burnColor,t*step(0.0001,_BurnAmount));//根据t混合两种颜色
			return fixed4(finalColor,1.0);

		}
		ENDCG
		}
		Pass{//投射阴影Pass
			Tags {"LightMode" = "ShadowCaster"} //注意LightMode的设置
			CGPROGRAM

			#pragma vertex vert
			#pragma fragment frag 
			#include "UnityCG.cginc"

			fixed _BurnAmount;
			sampler2D _BurnMap;
			float4 _BurnMap_ST;

			struct v2f{
				V2F_SHADOW_CASTER; //定义阴影投射所需变量
				float2 uvBurnMap:TEXCOORD0;
			};
			v2f vert(appdata_base v){
				v2f o;
				TRANSFER_SHADOW_CASTER_NORMALOFFSET(o) //由Unity填充，注意输入结构体名为v，包含变量vertex与normal，计算后输出变量至o
				o.uvBurnMap = TRANSFORM_TEX(v.texcoord,_BurnMap);
				return o;
			}
			fixed4 frag(v2f i):SV_Target{
				fixed3 burn = tex2D(_BurnMap,i.uvBurnMap);
				clip(burn.r - _BurnAmount);//剔除透明片元
				SHADOW_CASTER_FRAGMENT(i) //由Unity完成阴影投射
			}
			ENDCG
		}
	}
	Fallback "Diffuse"
}
