using UnityEngine;
using System.Collections;


public class MotionBlurWithDepthTexture :PostEffectsBase {
	public Shader motionBlurShader;
	private Material motionBlurMaterial = null;

	public Material material
	{
		get
		{
			motionBlurMaterial = CheckShaderAndCreateMaterial(motionBlurShader,motionBlurMaterial);
			return motionBlurMaterial;
		}
	}
	[Range(0.0f,1.0f)]
	public float blurSize = 0.5f;

	///定义相机变量，以获取camera组件
	private Camera myCamera;
	public Camera camera
	{
		get
		{
			if (myCamera == null)
			{
				myCamera = GetComponent<Camera>();
			}
			return myCamera;
		}
	}
	private Matrix4x4 previousViewProjectMatrix;//上一帧的视角投影(V*P)矩阵  默认创建单位矩阵
	void OnEnable() 
	{
		camera.depthTextureMode|=DepthTextureMode.Depth;// 请求相机生成深度纹理
		previousViewProjectMatrix = camera.projectionMatrix * camera.worldToCameraMatrix;// 初始化上一帧矩阵：投影矩阵 × 世界到相机矩阵
	}
	void OnRenderImage(RenderTexture src,RenderTexture dest)
	{
			if (material!= null)
		{
			material.SetFloat("_BlurSize",blurSize);
			material.SetMatrix("_PreviousViewProjectionMatrix",previousViewProjectMatrix);
			Matrix4x4 currentViewProjectionMatrix = camera.projectionMatrix *camera.worldToCameraMatrix;//生成对应矩阵
			Matrix4x4 currentViewProjectionInverseMatrix = currentViewProjectionMatrix.inverse;//生成对应矩阵
			material.SetMatrix("_CurrentViewProjectionInverseMatrix",currentViewProjectionInverseMatrix);
			previousViewProjectMatrix = currentViewProjectionMatrix;//生成对应矩阵

			Graphics.Blit(src,dest,material);
		}
		else Graphics.Blit(src,dest);

	}
}
