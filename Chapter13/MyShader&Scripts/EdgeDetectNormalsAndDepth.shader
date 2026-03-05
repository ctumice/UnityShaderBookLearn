Shader "Unlit/EdgeDetectNormalsAndDepth"    //使用深度与法线纹理进行边缘检测

{
    Properties
    {
        _MainTex ("Base(RGB)", 2D) = "white" {}
        _EdgeOnly ("EdgeOnly", Float) = 1.0
        _EdgeTrans ("EdgeTrans", Float) = 0.0
        _EdgeColor ("EdgeColor", Color) =  (0, 0, 0, 1)
        _BackgroundColor ("BackgroundColor", Color) =  (1, 1, 1, 1)
        _SampleDistance ("SampleDistance", Float) = 1.0
        _Sensitivity ("Sensitivity", Vector) =  (1, 1, 1, 1)
    }
    SubShader
    {
        CGINCLUDE

        #include "UnityCG.cginc"
        sampler2D _MainTex;
        half4 _MainTex_TexelSize;
        fixed _EdgeOnly;
        fixed4 _EdgeColor;
        fixed4 _BackgroundColor;
        float _SampleDistance;
        float _EdgeTrans;
        half4 _Sensitivity;
        sampler2D _CameraDepthNormalsTexture;

        struct v2f
        {
            float4 pos : SV_POSITION;
            half2 uv[5] : TEXCOORD0;//定义uv数组
        };

        v2f vert(appdata_img v)
        {
            v2f o;
            o.pos = mul(UNITY_MATRIX_MVP, v.vertex);

            half2 uv = v.texcoord;
            o.uv[0] = uv;
            #if UNITY_UV_STARTS_AT_TOP
            if (_MainTex_TexelSize.y < 0)
            {
                uv.y = 1 - uv.y;
            }
            #endif
			///指定当前像素使用Roberts算子需采样的uv位置，即对角线位置
            o.uv[1] = uv + _MainTex_TexelSize.xy * half2(1, 1) * _SampleDistance;//采样距离。影响描边粗细
            o.uv[2] = uv + _MainTex_TexelSize.xy * half2(-1, -1) * _SampleDistance;
            o.uv[3] = uv + _MainTex_TexelSize.xy * half2(-1, 1) * _SampleDistance;
            o.uv[4] = uv + _MainTex_TexelSize.xy * half2(1, -1) * _SampleDistance;
            return o;

        }

        half CheckSame(half4 center, half4 target)//定义判断采样像素深度、法线是否相同的函数，在片元着色器中调用
        {
            half2 centerNormal = center.xy;
            float centerDepth = DecodeFloatRG(center.zw);
            half2 targetNormal = target.xy;
            float targetDepth = DecodeFloatRG(target.zw);

            half2 diffNormal = abs(centerNormal - targetNormal) * _Sensitivity.x;
            int isNormalSame = (diffNormal.x + diffNormal.y) < 0.1;//判断法线是否相近

            float diffDepth = abs(centerDepth - targetDepth) * _Sensitivity.y;
            int isDepthSame = diffDepth < 0.1 * centerDepth;//判断深度是否相近
            return (isNormalSame * isDepthSame) ? 1.0 : 0.0;//只有法线与深度均相似时返回1

        }



        fixed4 fragRobertsCrossDepthAndNormals(v2f i) : SV_Target
        {
            half4 sample1 = tex2D(_CameraDepthNormalsTexture, i.uv[1]);
            half4 sample2 = tex2D(_CameraDepthNormalsTexture, i.uv[2]);
            half4 sample3 = tex2D(_CameraDepthNormalsTexture, i.uv[3]);
            half4 sample4 = tex2D(_CameraDepthNormalsTexture, i.uv[4]);
            half edge = 1.0;
            edge *= CheckSame(sample1, sample2);
            edge *= CheckSame(sample3, sample4);//只要有一者的法线/深度不同，则该像素edge=0，即存在边缘
            /*  原代码 
                                                _EdgeColor = lerp(_EdgeColor, tex2D(_MainTex, i.uv[0]), _EdgeTrans);
                                                fixed4 withEdgeColor = lerp(_EdgeColor, tex2D(_MainTex, i.uv[0]), edge);
                                                fixed4 onlyEdgeColor = lerp(_EdgeColor, _BackgroundColor, edge);
                                                return lerp(withEdgeColor, onlyEdgeColor, _EdgeOnly);
                                            	*/
            //修改代码，添加了描边透明度
            fixed4 mixColor = lerp(tex2D(_MainTex, i.uv[0]), _BackgroundColor, _EdgeOnly);//根据设置的参数混合图像和纯色背景
            fixed4 edgeColorWithTrans = lerp(_EdgeColor, mixColor, _EdgeTrans);//描边颜色
            fixed4 withEdgeColor = lerp(edgeColorWithTrans, mixColor, edge);//两者叠加
            return withEdgeColor;
        }

        ENDCG

        Pass
        {
            ZTest Always
            Cull Off
            ZWrite Off

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment fragRobertsCrossDepthAndNormals

            ENDCG

        }

    }
    Fallback Off


}