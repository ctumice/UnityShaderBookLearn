using UnityEngine;
using System.Collections;


public class FogWithDepthTexture : PostEffectsBase
{
	public Shader fogShader;
	private Material fogMaterial = null;
	public Material material
	{
		get
		{
			fogMaterial = CheckShaderAndCreateMaterial(fogShader, fogMaterial);
			return fogMaterial;
		}
	}
	private Camera myCamera;
	public Camera camera
	{
		get
		{
			if (myCamera == null)
			{
				myCamera = GetComponent<Camera>();// 获取camera组件  以取得相机的fov、ner、far等属性
			}
			return myCamera;
		}
	}
	private Transform myCameraTransform;
	public Transform cameraTransform
	{
		get
		{
			if (myCameraTransform == null)
			{
				myCameraTransform = camera.transform; //获取transform组件，以取得相机各方向在世界空间下的位置
			}
			return myCameraTransform;
		}
	}
	[Range(0.0f, 3.0f)]
	public float fogDensity = 1.0f;
	public Color fogColor = Color.white;

	public float fogStart = 0.0f; //雾的起始高度
	public float fogEnd = 2.0f; //雾的结束高度

	void OnEnable()     //OnEnable() 是 Unity 的生命周期函数，在组件变为启用状态时自动调用。  将摄像机设置为启用深度纹理的渲染
	{
		camera.depthTextureMode |= DepthTextureMode.Depth; //添加该模式，可以在对应的shader中直接定义sampler2D _CameraDepthTexture;即可自动访问深度纹理
	}

	/*
	public enum DepthTextureMode
	{
    	None = 0,                // 不生成深度纹理
    	Depth = 1,               // 生成深度纹理
    	DepthNormals = 2,        // 生成深度+法线纹理
    	MotionVectors = 4        // 生成运动向量纹理
	}

	*/



	void OnRenderImage(RenderTexture src, RenderTexture dest)
	{
		if (material != null)
		{
			Matrix4x4 frustumCorners = Matrix4x4.identity; //定义相机到 near面四个角的向量并存储到矩阵中

			float fov = camera.fieldOfView;
			float near = camera.nearClipPlane;
			float far = camera.farClipPlane;
			float aspect = camera.aspect;

			float halfHeight = near * Mathf.Tan(fov * 0.5f * Mathf.Deg2Rad);
			Vector3 toRight = cameraTransform.right * halfHeight * aspect;
			Vector3 toTop = cameraTransform.up * halfHeight;

			Vector3 topLeft = cameraTransform.forward * near + toTop - toRight;
			float scale = topLeft.magnitude / near; //near面一角到相机的距离（即取模长） / near面的深度
			topLeft.Normalize();
			topLeft *= scale;//通过乘以scale因子，得到的向量在shader中与点的深度相乘即为点到相机的距离向量

			Vector3 topRight = cameraTransform.forward * near + toTop + toRight;
			topRight.Normalize();//归一化
			topRight *= scale;

			Vector3 bottomLeft = cameraTransform.forward * near - toTop - toRight;
			bottomLeft.Normalize();
			bottomLeft *= scale;

			Vector3 bottomRight = cameraTransform.forward * near - toTop + toRight;
			bottomRight.Normalize();
			bottomRight *= scale;

			frustumCorners.SetRow(0, bottomLeft);
			frustumCorners.SetRow(1, bottomRight);
			frustumCorners.SetRow(2, topRight);
			frustumCorners.SetRow(3, topLeft);

			material.SetMatrix("_FrustumCornersRay", frustumCorners);
			material.SetMatrix("_ViewProjectionInverseMatrix", (camera.projectionMatrix * camera.worldToCameraMatrix).inverse);

			material.SetFloat("_FogDensity", fogDensity);
			material.SetColor("_FogColor", fogColor);
			material.SetFloat("_FogStart", fogStart);
			material.SetFloat("_FogEnd", fogEnd);

			Graphics.Blit(src, dest, material);
		}
		else Graphics.Blit(src, dest);
	}
}
