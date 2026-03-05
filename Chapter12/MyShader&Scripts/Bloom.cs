using UnityEngine;
using System.Collections;

public class Bloom: PostEffectsBase
{
    public Shader bloomShader;
	private Material bloomMaterial = null;
    private Material material
    {
        get
        {
            bloomMaterial = CheckShaderAndCreateMaterial(bloomShader,bloomMaterial);
            return bloomMaterial;
        }
    }

    // Blur iterations - larger number means more blur. 高斯模糊迭代次数
	[Range(0, 4)]
	public int iterations = 3;
	
	// Blur spread for each iteration - larger value means more blur
	[Range(0.2f, 3.0f)]
	public float blurSpread = 0.6f;

	[Range(1, 8)]
	public int downSample = 2;

	[Range(0.0f, 4.0f)]
	public float luminanceThreshold = 0.6f;

 void OnRenderImage (RenderTexture src, RenderTexture dest) {
		if (material != null) {
			material.SetFloat("_LuminanceThreshold", luminanceThreshold);//将值赋予shader中变量

			int rtW = src.width/downSample;//缩放尺寸，减少采样数以提高性能
			int rtH = src.height/downSample;
			
			RenderTexture buffer0 = RenderTexture.GetTemporary(rtW, rtH, 0);//获取缩放后大小的临时缓冲
			buffer0.filterMode = FilterMode.Bilinear;
			
			Graphics.Blit(src, buffer0, material, 0);//调用Pass1 提取亮部区域图像
			
			for (int i = 0; i < iterations; i++) {//调用Pass2、3 对亮区图像进行高斯模糊
				material.SetFloat("_BlurSize", 1.0f + i * blurSpread);
				
				RenderTexture buffer1 = RenderTexture.GetTemporary(rtW, rtH, 0);
				
				// Render the vertical pass
				Graphics.Blit(buffer0, buffer1, material, 1);
				
				RenderTexture.ReleaseTemporary(buffer0);
				buffer0 = buffer1;
				buffer1 = RenderTexture.GetTemporary(rtW, rtH, 0);
				
				// Render the horizontal pass
				Graphics.Blit(buffer0, buffer1, material, 2);
				
				RenderTexture.ReleaseTemporary(buffer0);
				buffer0 = buffer1;
			}

			material.SetTexture ("_Bloom", buffer0);  //将模糊结果存储至shader中的_Bloom纹理中
			Graphics.Blit (src, dest, material, 3);  //调用Pass4 将原图像和_Bloom图像的混合

			RenderTexture.ReleaseTemporary(buffer0);
		} else {
			Graphics.Blit(src, dest);
		}
	}
}

