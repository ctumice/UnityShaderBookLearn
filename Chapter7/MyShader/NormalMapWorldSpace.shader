Shader "Unlit/NormalMapWorldSpace" //在世界空间下进行光照计算
{
	Properties{
		_Color ("Color Tint",Color) = (1,1,1,1)
		_MainTex ("Main Tex",2D) = "white"{}
		_BumpMap ("Normal Map",2D) = "bump"{}  //默认bump即模型自带的法线信息
		_BumpScale ("Bump Scale",Float) = 1.0  //控制法线贴图对光照的影响权重（0-1）
		_Specular ("Specular",Color) = (1,1,1,1)
		_Gloss ("Gloss",Range (8.0,256)) = 20
	}
	SubShader{
		Pass{
			Tags {"LightMode" = "ForwardBase"}
			CGPROGRAM

			#pragma vertex vert
			#pragma fragment frag

			#include "Lighting.cginc"

			fixed4 _Color;
			sampler2D _MainTex;
			float4 _MainTex_ST;//存储unity中对uv偏移与缩放的设置(xy,zw)
			sampler2D _BumpMap;
			float4 _BumpMap_ST;
			float _BumpScale;
			fixed4 _Specular;
			float _Gloss;

			struct a2v {
				float4 vertex : POSITION;//需要w分量区分点与矢量,以及与矩阵的计算
				float3 normal :NORMAL;//模型空间下的向量
				float4 tangent :TANGENT;  //模型空间下的向量，需要w分量决定副切线的方向性
				float4 texcoord:TEXCOORD0;
			};

			struct v2f {
				float4 pos:POSITION;
				float4 uv :TEXCOORD0; //需要存储两张图的uv，所以使用float4
				float4 TtoW0 : TEXCOORD1;   
				float4 TtoW1 : TEXCOORD2;  
				float4 TtoW2 : TEXCOORD3;
				//传递顶点着色器中计算出的3x3变换矩阵，需要用到三个寄存器
				//一个插值寄存器最多存储float4大小的变量，利用多余的一个分量存储世界空间下的顶点位置
			};

			v2f vert(a2v v){
				v2f o;
				o.pos = mul(UNITY_MATRIX_MVP,v.vertex);
				o.uv.xy = v.texcoord.xy * _MainTex_ST.xy +_MainTex_ST.zw;
				o.uv.zw = v.texcoord.xy * _BumpMap_ST.xy +_BumpMap_ST.zw;
				
				
			
				float3 worldPos = mul(_Object2World,v.vertex).xyz;
				fixed3 worldNormal = UnityObjectToWorldNormal(v.normal);
				fixed3 worldTangent = UnityObjectToWorldDir(v.tangent.xyz);
				fixed3 worldBinormal = cross(worldNormal,worldTangent)*v.tangent.w;
			
				//计算变换矩阵并存储在结构体中
				o.TtoW0 = float4(worldTangent.x,worldBinormal.x,worldNormal.x,worldPos.x);
				o.TtoW1 = float4(worldTangent.y,worldBinormal.y,worldNormal.y,worldPos.y);
				o.TtoW2 = float4(worldTangent.z,worldBinormal.z,worldNormal.z,worldPos.z);
				

				return o;
			
			}

			fixed4 frag (v2f i):SV_Target{
					float3 worldPos = float3(i.TtoW0.w,i.TtoW1.w,i.TtoW2.w);
					fixed3 lightDir = normalize(UnityWorldSpaceLightDir(worldPos));
					fixed3 viewDir = normalize(UnityWorldSpaceViewDir(worldPos));

					fixed3 bump = UnpackNormal(tex2D(_BumpMap,i.uv.zw));
					bump.xy *= _BumpScale;
					bump.z = sqrt(1.0-saturate(dot(bump.xy,bump.xy)));
					bump = normalize(half3(dot(i.TtoW0.xyz, bump), dot(i.TtoW1.xyz, bump), dot(i.TtoW2.xyz, bump)));
					//处理法向并将其从切线空间转到世界空间 （half：16位浮点类型）
					
				
					fixed3 albedo = tex2D(_MainTex,i.uv).rgb * _Color.rgb; //反射率
					fixed3 diffuse = _LightColor0.rgb *albedo * max(0,dot(bump,lightDir)); //漫反射，使用采样的bump值作为法向
					fixed3 ambient = UNITY_LIGHTMODEL_AMBIENT.rgb *albedo;

					fixed3 halfDir = normalize(lightDir+ viewDir);
					fixed3 specular = _LightColor0.rgb * _Specular.rgb *pow(max(0,dot(bump,halfDir)),_Gloss);

					return fixed4(specular+ambient+diffuse,1.0);
					
					 

			}
			ENDCG

		}
	}
	Fallback "Specular"
}
