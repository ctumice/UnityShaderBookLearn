Shader "Unlit/Fresnel"
{
    Properties
    {
        _Color("Color Tint", Color) = (0, 0, 0, 0)
        _FresnelScale("FresnelScale", Range(0,1)) = 0.5
        _Cubemap("ReflectionCubemap", Cube) = "_Skybox"{}
    }
    SubShader
    {
        Tags
        {
            "RenderType" = "Opaque" "Queue" = "Geometry"
        }

        Pass
        {
            Tags
            {
                "LightMode" = "ForwardBase"
            }

            CGPROGRAM
            #pragma multi_compile_fwdbase
            #include "Lighting.cginc"
            #include "AutoLight.cginc"
            #pragma vertex vert
            #pragma fragment frag

            fixed4 _Color;
            float _FresnelScale;
            samplerCUBE _Cubemap;

            struct a2v
            {
                float4 vertex : POSITION;
                float3 normal : NORMAL;
            };

            struct v2f
            {
                float4 pos : SV_POSITION;
                float3 worldViewDir : TEXCOORD0;
                float3 worldPos : TEXCOORD1;
                float3 worldNormal : TEXCOORD2;
                float3 worldRefl : TEXCOORD3;
                SHADOW_COORDS(4)
            };
            v2f vert (a2v v)
            {
                v2f o;
                o.pos = mul(UNITY_MATRIX_MVP, v.vertex);
                o.worldPos = mul(_Object2World, v.vertex).xyz;
                o.worldViewDir = UnityWorldSpaceViewDir(o.worldPos);
                o.worldNormal = UnityObjectToWorldNormal(v.normal);
                o.worldRefl = reflect(-normalize(o.worldViewDir), normalize(o.worldNormal)); //计算反射方向
                TRANSFER_SHADOW(o);
                return o;
            }

            fixed4 frag (v2f i) : SV_Target
            {
                fixed3 worldNormal = normalize(i.worldNormal);
                fixed3 worldViewDir = normalize(i.worldViewDir);
                fixed3 worldLightDir = UnityWorldSpaceLightDir(i.worldPos);
                fixed3 ambient = UNITY_LIGHTMODEL_AMBIENT.xyz;
                UNITY_LIGHT_ATTENUATION(atten, i, i.worldPos);

                fixed3 reflection = texCUBE(_Cubemap, i.worldRefl).rgb;
				//使用schlick菲涅耳近似公式，通过_FresnelScale控制菲涅尔强度，越接近0菲涅尔效果越强
                fixed fresnel = _FresnelScale + (1 - _FresnelScale) * pow((1 - dot(worldViewDir,worldNormal)), 5);

                fixed3 diffuse = _LightColor0.rgb * _Color.rgb * max(0, dot(worldNormal, worldLightDir));
                fixed3 color = ambient + lerp(diffuse, reflection, saturate(fresnel)) * atten;//根据菲涅尔效果混合漫反射和反射光照,也有将fresnel和反射光照相乘后叠加在漫反射上的做法
				
                return fixed4(color, 1.0);

            }
			ENDCG

        }

		

    }
	Fallback "Reflective/VertexLit"
}
