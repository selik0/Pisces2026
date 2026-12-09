// 功能：UI 图片颜色叠加 Shader。
// 用途：先将图片转换为感知亮度灰度，再与指定颜色相乘，透明像素只保留原 Alpha。
// 适用场景：按钮禁用态、已领取奖励、未解锁道具和状态颜色提示。
// 兼容：支持 UGUI 的 Mask、RectMask2D、Stencil、Alpha Clip、Sprite Atlas 和 External Alpha。
Shader "UI/Grayscale"
{
    Properties
    {
        // PerRendererData 允许 CanvasRenderer 为每个 UI 实例提供纹理。
        [PerRendererData] _MainTex ("Sprite Texture", 2D) = "white" {}
        _Color ("Tint", Color) = (1,1,1,1)
        // 该颜色作为灰度色调，不会改变图片 Alpha。
        _GrayColor ("Gray Color", Color) = (0.5,0.5,0.5,1)
        [PerRendererData] _AlphaTex ("External Alpha", 2D) = "white" {}
        [PerRendererData] _EnableExternalAlpha ("Enable External Alpha", Float) = 0
        // 以下属性用于兼容 Mask、RectMask2D 和嵌套 UI 裁剪。
        _StencilComp ("Stencil Comparison", Float) = 8
        _Stencil ("Stencil ID", Float) = 0
        _StencilOp ("Stencil Operation", Float) = 0
        _StencilWriteMask ("Stencil Write Mask", Float) = 255
        _StencilReadMask ("Stencil Read Mask", Float) = 255
        _ColorMask ("Color Mask", Float) = 15
        [Toggle(UNITY_UI_ALPHACLIP)] _UseUIAlphaClip ("Use Alpha Clip", Float) = 0
    }
    SubShader
    {
        Tags { "Queue"="Transparent" "IgnoreProjector"="True" "RenderType"="Transparent" "PreviewType"="Plane" "CanUseSpriteAtlas"="True" }
        Stencil { Ref [_Stencil] Comp [_StencilComp] Pass [_StencilOp] ReadMask [_StencilReadMask] WriteMask [_StencilWriteMask] }
        Cull Off Lighting Off ZWrite Off ZTest [unity_GUIZTestMode] Blend SrcAlpha OneMinusSrcAlpha ColorMask [_ColorMask]
        Pass
        {
            CGPROGRAM
            #pragma vertex UIVert
            #pragma fragment Frag
            #pragma target 2.0
            #pragma multi_compile_local _ UNITY_UI_CLIP_RECT
            #pragma multi_compile_local _ UNITY_UI_ALPHACLIP
            #pragma multi_compile_local _ PIXELSNAP_ON
            #pragma multi_compile_local _ ETC1_EXTERNAL_ALPHA
            sampler2D _MainTex; sampler2D _AlphaTex; float4 _MainTex_ST; fixed4 _Color; fixed4 _TextureSampleAdd; float4 _ClipRect; float _EnableExternalAlpha;
            fixed4 _GrayColor;
            #include "UICommon.cginc"
            fixed4 Frag(UIVertexData input) : SV_Target
            {
                fixed4 color = SampleUI(input.texcoord) * input.color;
                // 仅处理非透明像素，保持原图片 Alpha 和 CanvasGroup 透明度。
                if (color.a > 0.0h)
                {
                    // 使用感知亮度而不是 RGB 平均值，绿色对亮度的贡献更高，灰度观感更自然。
                    half luminance = dot(color.rgb, half3(0.299h, 0.587h, 0.114h));
                    color.rgb = luminance.xxx * _GrayColor.rgb;
                }
                // 灰度只依赖当前节点的图片采样结果，不读取场景世界坐标。
                ApplyUIClip(input.localPosition, color);
                return color;
            }
            ENDCG
        }
    }
}
