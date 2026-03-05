using UnityEngine;
using System.Collections;


public class EdgeDetectNormalsAndDepth : PostEffectsBase
{
	public Shader edgeDetectShader;
	private Material edgeDetectMaterial = null;
	public Material material
	{
		get
		{
			edgeDetectMaterial = CheckShaderAndCreateMaterial(edgeDetectShader, edgeDetectMaterial);
			return edgeDetectMaterial;
		}
	}
	[Range(0.0f, 1.0f)]
	public float edgeOnly = 1.0f; //描边层和原图像的混合权重

	[Range(0.0f, 1.0f)]
	public float edgeTrans = 0.0f;//描边透明度
	public Color edgeColor = Color.black; //描边颜色
	public Color backgroundColor = Color.white; //描边层背景颜色
	public float sampleDistance = 1.0f;//采样距离
	public float sensitivityDepth = 1.0f;//计算边缘时，通过深度判断的敏感度
	public float sensitivityNormals = 1.0f;//计算边缘时，通过法线判断的敏感度
	private Camera myCamera;
	public Camera camera
	{
		get
		{
			if (myCamera == null) myCamera = GetComponent<Camera>();
			return myCamera;
		}
	}
	void OnEnable()
	{
		camera.depthTextureMode |= DepthTextureMode.DepthNormals;
	}

	[ImageEffectOpaque]
	void OnRenderImage(RenderTexture src, RenderTexture dest)
	{
		if (material != null)
		{
			material.SetFloat("_EdgeOnly", edgeOnly);
			material.SetFloat("_EdgeTrans", edgeTrans);
			material.SetColor("_BackgroundColor", backgroundColor);
			material.SetColor("_EdgeColor", edgeColor);
			material.SetFloat("_SampleDistance", sampleDistance);
			material.SetVector("_Sensitivity", new Vector4(sensitivityNormals, sensitivityDepth, 0.0f, 0.0f));

			Graphics.Blit(src, dest, material);
		}
		else Graphics.Blit(src, dest);
	}

}
