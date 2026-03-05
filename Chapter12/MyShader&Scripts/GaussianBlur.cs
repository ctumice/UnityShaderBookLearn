using UnityEngine;
using System.Collections;

public class GaussianBlur : PostEffectsBase {
	public Shader gaussianBlurShader;
	private Material gaussianBlurMaterial = null;

	public Material material
    {
        get
        {
            gaussianBlurMaterial = CheckShaderAndCreateMaterial(gaussianBlurShader,gaussianBlurMaterial);
			return gaussianBlurMaterial;
        }
    }
	
	[Range(0,4)]
	public int iterations = 3; //模糊迭代次数

	[Range(0.2f,3.0f)]
	public float blurSpread = 0.6f;	//模糊范围

	[Range(1,8)]
	public int downSample = 2; //缩放系数
/*  基础实现
	void OnRenderImage(RenderTexture src,RenderTexture dest)
    {
        if (material != null)
        {
            int rtW = src.width;
			int rtH = src.height;
			RenderTexture buffer = RenderTexture.GetTemporary(rtW,rtH,0);

			Graphics.Blit(src,buffer,material,0);
			Graphics.Blit(buffer,dest,material,1);

			RenderTexture.ReleaseTemporary(buffer);			
        }
        else
        {
            Graphics.Blit(src,dest);
        }
    }
	*/

	//加入 downSample降采样 以及 iterations高斯迭代次数
	    void OnRenderImage(RenderTexture src ,RenderTexture dest)
    {
        if (material != null)
        {
            int rtW = src.width / downSample;
			int rtH = src.height /downSample;

			RenderTexture buffer0  =RenderTexture.GetTemporary(rtW,rtH,0);//使用降采样的尺寸声明缓冲区大小
			buffer0.filterMode = FilterMode.Bilinear;//设置滤波模式为双线性

			Graphics.Blit(src,buffer0);

			for (int i = 0;i< iterations; i++)
            {
                material.SetFloat("_BlurSize", 1.0f + i * blurSpread);

				RenderTexture buffer1 = RenderTexture.GetTemporary(rtW,rtH,0);

				Graphics.Blit(buffer0,buffer1,material,0);//调用shader中第一个Pass

				RenderTexture.ReleaseTemporary(buffer0);//释放buffer0
				buffer0 = buffer1;
				buffer1 = RenderTexture.GetTemporary(rtW,rtH,0);

				Graphics.Blit(buffer0,buffer1,material,1);//调用shader中第二个Pass
				
				RenderTexture.ReleaseTemporary(buffer0);
				buffer0 = buffer1;

            }
			Graphics.Blit(buffer0,dest);//最后将buffer0图像显示在屏幕上
			RenderTexture.ReleaseTemporary(buffer0);

        }
        else
        {
            Graphics.Blit(src,dest);
        }
    }
}
