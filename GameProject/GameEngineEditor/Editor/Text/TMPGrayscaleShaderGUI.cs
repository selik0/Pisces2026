using TMPro.EditorUtilities;
using UnityEditor;

namespace GameEngineEditor
{
    /// <summary>
    /// 在 TextMeshPro SDF 标准材质面板后追加灰度色调属性。
    /// </summary>
    public class TMPGrayscaleShaderGUI : TMP_SDFShaderGUI
    {
        public override void OnGUI(MaterialEditor materialEditor, MaterialProperty[] properties)
        {
            base.OnGUI(materialEditor, properties);

            MaterialProperty grayColorProperty = FindProperty("_GrayColor", properties, false);
            if (grayColorProperty == null)
            {
                return;
            }

            EditorGUILayout.Space();
            EditorGUILayout.LabelField("扩展效果", EditorStyles.boldLabel);
            materialEditor.ShaderProperty(grayColorProperty, "灰度色调");
        }
    }
}
