Shader "Unlit/NormalMapTangentSpace" //在切线空间下进行光照计算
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
				float3 lightdir :TEXCOORD1;
				float3 viewdir:TEXCOORD2;

			};

			v2f vert(a2v v){
				v2f o;
				o.pos = mul(UNITY_MATRIX_MVP,v.vertex);
				o.uv.xy = v.texcoord.xy * _MainTex_ST.xy +_MainTex_ST.zw;
				o.uv.zw = v.texcoord.xy * _MainTex_ST.xy +_MainTex_ST.zw;
				//以下代码直接从模型空间转到切线空间
				//float3 binormal = cross( normalize(v.normal), normalize(v.tangent.xyz) ) * v.tangent.w;
				// Construct a matrix which transform vectors from object space to tangent space
				//float3x3 rotation = float3x3(v.tangent.xyz, binormal, v.normal);
				//或者使用内置函数：
				//TANGENT_SPACE_ROTATION; 	//以上得到副切线binormal与rotation矩阵，使用前提是两坐标系缩放需统一
				//o.lightdir = mul(rotation,ObjSpaceLightDir(v.vertex).xyz);
				//o.viewdir = mul(rotation,ObjSpaceViewDir(v.vertex).xyz);
				
				//以下代码先转到世界空间再进行变换，且可处理非统一缩放的坐标系，适用性更高
				// can handle both uniform and non-uniform scales
				fixed3 worldNormal = UnityObjectToWorldNormal(v.normal);
				fixed3 worldTangent = UnityObjectToWorldDir(v.tangent.xyz);
				fixed3 worldBinormal = cross(worldNormal,worldTangent)*v.tangent.w;
				float3x3 worldToTangent = float3x3 (worldTangent,worldBinormal,worldNormal); 
				//TBN为行排列，相当于tangentToWorld转置矩阵，也就是逆矩阵（因为TBN转化到世界空间时函数对他们进行了规格化，是正交基向量）
				/*float4x4 tangentToWorld = float4x4(worldTangent.x, worldBinormal.x, worldNormal.x, 0.0,
												   worldTangent.y, worldBinormal.y, worldNormal.y, 0.0,
												   worldTangent.z, worldBinormal.z, worldNormal.z, 0.0,
												   0.0, 0.0, 0.0, 1.0);
				*/

				o.lightdir =mul( worldToTangent ,WorldSpaceLightDir(v.vertex));
				o.viewdir = mul(worldToTangent,WorldSpaceViewDir(v.vertex));
				return o;
			
			}

			fixed4 frag (v2f i):SV_Target{
					fixed3 tangentLightDir = normalize(i.lightdir);
					fixed3 tangentViewDir = normalize(i.viewdir);
					fixed4 packedNormal = tex2D(_BumpMap,i.uv.zw);//获取normalMAP uv坐标
					fixed3 tangentNormal;
					
					tangentNormal = UnpackNormal(packedNormal);//若将法线纹理在unity中表示为normal map，则其rgb不再代表法线方向xyz，需要UnpackNormal函数来得到法线方向
					//若为rgb格式，则 return packednormal.xyz * 2 - 1;
					tangentNormal.xy *=_BumpScale;
					tangentNormal.z = sqrt(1.0-saturate(dot(tangentNormal.xy,tangentNormal.xy)));//贴图只记录xy数值，因为由单位向量的性质x^2+y^2+z^2 = 1可以求z

					fixed3 albedo = tex2D(_MainTex,i.uv).rgb * _Color.rgb;
					fixed3 diffuse = _LightColor0.rgb *albedo * max(0,dot(tangentNormal,tangentLightDir));
					fixed3 ambient = UNITY_LIGHTMODEL_AMBIENT.xyz *albedo;

					fixed3 halfDir = normalize(tangentLightDir+ tangentViewDir);
					fixed3 specular = _LightColor0.rgb * _Specular.rgb *pow(max(0,dot(tangentNormal,halfDir)),_Gloss);

					return fixed4(specular+ambient+diffuse,1.0);
					
					 

			}
			ENDCG

		}
	}
	Fallback "Specular"
}
