using UnityEngine;
using System.Collections;


public class MotionBlur : PostEffectsBase {
	public Shader motionBlurShader;
	private Material motionBlurMaterial=null;

	public Material material{
		get
		{
			motionBlurMaterial = CheckShaderAndCreateMaterial(motionBlurShader,motionBlurMaterial);
			return motionBlurMaterial;
		}
	}

	[Range(0.0f,0.9f)]
	public float blurAmount= 0.5f;

	private RenderTexture accumulationTexture;

	void OnDisable()//下次启用运动模糊时清除之前的混合图像实例 // 销毁累积纹理实例，释放GPU内存
	{
		DestroyImmediate(accumulationTexture);
	}

	void OnRenderImage(RenderTexture src,RenderTexture dest)
	{
		if(material != null)
		{	
			//若累积纹理不符合要求，则新创建一个
			if(accumulationTexture == null || accumulationTexture.width != src.width ||accumulationTexture.height != src.height)
			{
				DestroyImmediate(accumulationTexture);
				accumulationTexture = new RenderTexture(src.width,src.height,0);
				accumulationTexture.hideFlags = HideFlags.HideAndDontSave;//设置该纹理在视图中隐藏且不保存到场景中
				Graphics.Blit(src,accumulationTexture);
			}
			
			// 标记累积纹理为"预期恢复"，允许纹理内容在渲染循环中被恢复
            // 告诉Unity该纹理会被重复使用和修改
			accumulationTexture.MarkRestoreExpected();

			material.SetFloat("_BlurAmount",1.0f-blurAmount);//设置shader中的混合系数

			Graphics.Blit(src,accumulationTexture,material);//叠加当前画面到accumulationTexture中 无索引参数则默认依次执行shader中的所有Pass
			Graphics.Blit(accumulationTexture,dest);//输出当前帧画面

		}
		else Graphics.Blit(src,dest);
		
	}


}
