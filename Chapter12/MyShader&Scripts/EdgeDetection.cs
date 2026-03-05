using UnityEngine;
using System.Collections;

public class EdgeDetection: PostEffectsBase
{
    public Shader edgeDetectShader;
    private Material edgeDetectMaterial = null;
	private Material material{
        get
        {
            edgeDetectMaterial = CheckShaderAndCreateMaterial(edgeDetectShader,edgeDetectMaterial);//调用基类的CheckShaderAndCreateMaterial方法来检查Shader并创建材质
			return edgeDetectMaterial;
        }
	}

	[Range(0.0f,1.0f)]
	public float edgeOnly = 0.0f;

	public Color egdeColor = Color.black;

	public Color backgroundColor = Color.black;

	void OnRenderImage(RenderTexture src ,RenderTexture dest)
    {
        if (material != null)//检查材质是否有效（是否能应用shader），有效则将参数传入该材质对应的shader中
        {
            material.SetFloat("_EdgeOnly",edgeOnly);
			material.SetColor("_EdgeColor",egdeColor);
			material.SetColor("_BackgroundColor",backgroundColor);
			
			Graphics.Blit(src,dest,material);
        }
        else
        {
            Graphics.Blit(src,dest);
        }
    }
}
