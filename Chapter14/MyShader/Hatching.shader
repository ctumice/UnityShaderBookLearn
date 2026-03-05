Shader "Unlit/Hatching" //素描风格,根据光照强度来混合多张不同素描浓度的纹理
{
    Properties
    {
        _Color ("ColorTint", Color) =  (1, 1, 1, 1)
        _TileFactor ("TileFactor", Float) = 1
        _Outline ("Ountline", Range(0,1)) = 0.1
        _Hatch0 ("Hatch0", 2D) = "white" {}
        _Hatch1 ("Hatch1", 2D) = "white" {}
        _Hatch2 ("Hatch2", 2D) = "white" {}
        _Hatch3 ("Hatch3", 2D) = "white" {}
        _Hatch4 ("Hatch4", 2D) = "white" {}
        _Hatch5 ("Hatch5", 2D) = "white" {}

    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" "Queue" = "Geometry" }

        UsePass "Unlit/ToonShading/OUTLINE"


        Pass
        {
            Tags { "LightMode" = "ForwardBase" }

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            // make fog work
            #pragma multi_compile_fwdbase

            #include "UnityCG.cginc"
            #include "Lighting.cginc"
			#include "AutoLight.cginc"
			#include "UnityShaderVariables.cginc"


            fixed4 _Color;
            float _TileFactor;
            //定义六张不同程度的素描纹理
            sampler2D _Hatch0;
            sampler2D _Hatch1;
            sampler2D _Hatch2;
            sampler2D _Hatch3;
            sampler2D _Hatch4;
            sampler2D _Hatch5;

            struct a2v
            {
                float4 vertex : POSITION;
                float4 tangent : TANGENT;
                float3 normal : NORMAL;
                float2 texcoord : TEXCOORD0;
            };
            struct v2f
            {
                float4 pos : SV_POSITION;
                float2 uv : TEXCOORD0;
                //存储六个权重
                fixed3 hatchWeight0 : TEXCOORD1;
                fixed3 hatchWeight1 : TEXCOORD2;
                float3 worldPos : TEXCOORD3;
                SHADOW_COORDS(4)
            };




            v2f vert(a2v v)
            {
                v2f o;
                o.pos = mul(UNITY_MATRIX_MVP, v.vertex);
                o.uv = v.texcoord.xy * _TileFactor; //根据平铺系数平铺纹理，系数越大重复纹理划分越多，纹理越密
                fixed3 worldLightDir = normalize(WorldSpaceLightDir(v.vertex));
                fixed3 worldNormal = UnityObjectToWorldNormal(v.normal);
                fixed diff = max(0, dot(worldLightDir, worldNormal)); //计算该点光照强度

                float hatchFactor = diff * 7.0; 
                o.hatchWeight0 = fixed3(0,0,0);
                o.hatchWeight1 = fixed3(0,0,0);

;               //分配权重给使用的贴图
                if (hatchFactor > 6.0)
                {
                    //pure white
                }
                else if (hatchFactor > 5.0)
                {
                    o.hatchWeight0.x = hatchFactor - 5.0;
                }
                else if (hatchFactor > 4.0)
                {
                    o.hatchWeight0.x = hatchFactor - 4.0;
                    o.hatchWeight0.y = 1.0 - o.hatchWeight0.x;
                }
                else if (hatchFactor > 3.0)
                {
                    o.hatchWeight0.y = hatchFactor - 3.0;
                    o.hatchWeight0.z = 1.0 - o.hatchWeight0.y;
                }
                else if (hatchFactor > 2.0)
                {
                    o.hatchWeight0.z = hatchFactor - 2.0;
                    o.hatchWeight1.x = 1.0 - o.hatchWeight0.z;
                }
                else if (hatchFactor > 1.0)
                {
                    o.hatchWeight1.x = hatchFactor - 1.0;
                    o.hatchWeight1.y = 1.0 - o.hatchWeight1.x;
                }
                else
                {
                    o.hatchWeight1.y = hatchFactor;
                    o.hatchWeight1.z = 1.0 - o.hatchWeight1.y;
                }
                o.worldPos = mul(_Object2World, v.vertex).xyz;
                TRANSFER_SHADOW(o);

                return o;
            }

            fixed4 frag(v2f i) : SV_Target
            {
                fixed4 hatchTex0 = tex2D(_Hatch0,i.uv)*i.hatchWeight0.x;
				fixed4 hatchTex1 = tex2D(_Hatch1,i.uv)*i.hatchWeight0.y;
				fixed4 hatchTex2 = tex2D(_Hatch2,i.uv)*i.hatchWeight0.z;
				fixed4 hatchTex3 = tex2D(_Hatch3,i.uv)*i.hatchWeight1.x;
				fixed4 hatchTex4 = tex2D(_Hatch4,i.uv)*i.hatchWeight1.y;
				fixed4 hatchTex5 = tex2D(_Hatch5,i.uv)*i.hatchWeight1.z;
				fixed4 whiteColor = fixed4(1,1,1,1) * (1-i.hatchWeight0.x - i.hatchWeight0.y - i.hatchWeight0.z - i.hatchWeight1.x - i.hatchWeight1.y - i.hatchWeight1.z);//剩下的权重就是纯白权重
				fixed4 hatchColor = hatchTex0 + hatchTex1 + hatchTex2 + hatchTex3 + hatchTex4+hatchTex5+whiteColor;
				UNITY_LIGHT_ATTENUATION(atten,i,i.worldPos);
				return fixed4(_LightColor0.rgb*hatchColor.rgb *_Color.rgb *atten,1.0);//乘上阴影系数增加真实感
             
            }
            ENDCG
        }
    }
	Fallback "Diffuse"
}