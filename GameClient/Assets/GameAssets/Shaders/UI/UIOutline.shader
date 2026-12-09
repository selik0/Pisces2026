// 功能：基于图片轮廓的 UI 描边 Shader。
// 用途：读取图片 Alpha 邻域，在图片轮廓内侧或外侧生成高亮线条。
// 适用场景：选中图标、头像高亮、稀有道具边框、重要按钮和新物品提示。
// 注意：描边通过邻域纹理采样实现，描边宽度越大，像素采样成本越高。
Shader "UI/Outline"
{
    Properties
    {
        [PerRendererData] _MainTex ("Sprite Texture", 2D) = "white" {}
        _Color ("Tint", Color) = (1,1,1,1)
        // 正距离向图片外侧偏移，负距离向图片内侧偏移，单位为纹理像素。
        _OutlineColor ("Outline Color", Color) = (1,1,1,1)
        _OutlineDistance ("Outline Distance", Range(-10,10)) = 0
        _OutlineWidth ("Outline Width", Range(0,10)) = 1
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
            sampler2D _MainTex; sampler2D _AlphaTex; float4 _MainTex_ST; float4 _MainTex_TexelSize; fixed4 _Color; fixed4 _TextureSampleAdd; float4 _ClipRect; float _EnableExternalAlpha;
            fixed4 _OutlineColor; half _OutlineDistance; half _OutlineWidth;
            #include "UICommon.cginc"

            half SampleOutlineAlpha(float2 uv, float2 offset)
            {
                half alpha = 0;
                alpha = max(alpha, SampleUI(uv + offset * float2(1, 0)).a);
                alpha = max(alpha, SampleUI(uv + offset * float2(-1, 0)).a);
                alpha = max(alpha, SampleUI(uv + offset * float2(0, 1)).a);
                alpha = max(alpha, SampleUI(uv + offset * float2(0, -1)).a);
                alpha = max(alpha, SampleUI(uv + offset * float2(1, 1)).a);
                alpha = max(alpha, SampleUI(uv + offset * float2(-1, 1)).a);
                alpha = max(alpha, SampleUI(uv + offset * float2(1, -1)).a);
                alpha = max(alpha, SampleUI(uv + offset * float2(-1, -1)).a);
                return alpha;
            }

            half SampleInnerAlpha(float2 uv, float2 offset)
            {
                half alpha = 1;
                alpha = min(alpha, SampleUI(uv + offset * float2(1, 0)).a);
                alpha = min(alpha, SampleUI(uv + offset * float2(-1, 0)).a);
                alpha = min(alpha, SampleUI(uv + offset * float2(0, 1)).a);
                alpha = min(alpha, SampleUI(uv + offset * float2(0, -1)).a);
                alpha = min(alpha, SampleUI(uv + offset * float2(1, 1)).a);
                alpha = min(alpha, SampleUI(uv + offset * float2(-1, 1)).a);
                alpha = min(alpha, SampleUI(uv + offset * float2(1, -1)).a);
                alpha = min(alpha, SampleUI(uv + offset * float2(-1, -1)).a);
                return alpha;
            }

            fixed4 Frag(UIVertexData input) : SV_Target
            {
                fixed4 color = SampleUI(input.texcoord) * input.color;
                float distance = abs(_OutlineDistance);
                float2 distanceOffset = _MainTex_TexelSize.xy * distance;
                float2 widthOffset = _MainTex_TexelSize.xy * (distance + _OutlineWidth);
                half outline;

                if (_OutlineDistance >= 0)
                {
                    // 外描边使用 Alpha 膨胀，两个膨胀范围的差值形成轮廓带。
                    half innerContour = SampleOutlineAlpha(input.texcoord, distanceOffset);
                    half outerContour = SampleOutlineAlpha(input.texcoord, widthOffset);
                    outline = saturate(outerContour - innerContour);
                    outline *= 1.0 - color.a;
                }
                else
                {
                    // 内描边使用 Alpha 腐蚀，保留图片内部靠近轮廓的区域。
                    half innerContour = SampleInnerAlpha(input.texcoord, distanceOffset);
                    half outerContour = SampleInnerAlpha(input.texcoord, widthOffset);
                    outline = saturate(innerContour - outerContour);
                }

                color.rgb = lerp(color.rgb, _OutlineColor.rgb, outline * _OutlineColor.a);
                color.a = max(color.a, outline * _OutlineColor.a);
                // 描边只读取当前节点纹理的局部 UV，不依赖场景世界坐标。
                ApplyUIClip(input.localPosition, color);
                return color;
            }
            ENDCG
        }
    }
}
