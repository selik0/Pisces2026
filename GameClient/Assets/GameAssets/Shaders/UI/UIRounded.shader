// 功能：UI 圆角矩形和圆形裁剪 Shader。
// 用途：在不修改 UI 网格的情况下，对图片或纯色 UI 进行圆角矩形或圆形裁剪。
// 适用场景：卡片、按钮、对话框、输入框、头像背景和道具面板。
Shader "UI/Rounded"
{
    Properties
    {
        [PerRendererData] _MainTex ("Sprite Texture", 2D) = "white" {}
        _Color ("Tint", Color) = (1,1,1,1)
        // 半径是最短边的归一化比例，1 代表最短边的一半。
        _Radius ("Radius", Range(0,1)) = 0.08
        // 开启后以 RectTransform 中心为圆心绘制圆形，适合圆形头像。
        [Toggle(UI_ROUNDED_CIRCLE)] _UseCircle ("Use Circle", Float) = 0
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
            // 生成圆形和圆角矩形两个 Shader 变体。
            #pragma shader_feature_local _ UI_ROUNDED_CIRCLE
            sampler2D _MainTex; sampler2D _AlphaTex; float4 _MainTex_ST; fixed4 _Color; fixed4 _TextureSampleAdd; float4 _ClipRect; float _EnableExternalAlpha;
            half _Radius;
            #include "UICommon.cginc"
            fixed4 Frag(UIVertexData input) : SV_Target
            {
                fixed4 color = SampleUI(input.texcoord) * input.color;
                // 四个角的圆心位于距相邻两条边 Radius 的位置，直边区域保持完全可见。
                // 圆心外的距离超过 Radius 后，像素落在对应四分之一圆之外。
                // 通过局部坐标与 UV 的导数还原当前 RectTransform 的半尺寸，不使用世界坐标。
                float width = abs(ddx(input.localPosition.x) / max(abs(ddx(input.localTexcoord.x)), 0.00001));
                float height = abs(ddy(input.localPosition.y) / max(abs(ddy(input.localTexcoord.y)), 0.00001));
                float2 halfSize = float2(width, height) * 0.5;
                float radius = min(halfSize.x, halfSize.y) * saturate(_Radius);
                // 使用原始局部 UV 减去 0.5，确保圆心是 RectTransform 几何中心，不受 Pivot 位置影响。
                float2 localPosition = (input.localTexcoord - 0.5) * float2(width, height);
                float distance;

                #ifdef UI_ROUNDED_CIRCLE
                // 以 RectTransform 中心为圆心，半径最大为矩形最短边的一半。
                distance = length(localPosition) - radius;
                #else
                // 普通模式使用四个角的四分之一圆构成圆角矩形。
                distance = RoundedBoxDistance(localPosition, halfSize, radius);
                #endif
                float edge = max(fwidth(distance), 0.0001);
                half shapeAlpha = 1.0 - smoothstep(0.0, edge, distance);
                color.a *= shapeAlpha;
                // 圆角计算使用当前 RectTransform 的局部顶点坐标，不受节点世界位置影响。
                ApplyUIClip(input.localPosition, color);
                return color;
            }
            ENDCG
        }
    }
}
