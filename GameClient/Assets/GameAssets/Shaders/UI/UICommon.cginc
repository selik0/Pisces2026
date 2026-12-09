#ifndef PISCES_UI_COMMON_INCLUDED
#define PISCES_UI_COMMON_INCLUDED

// 所有自定义 UGUI Shader 共用的顶点、纹理采样和裁剪逻辑。
#include "UnityCG.cginc"
#include "UnityUI.cginc"

// 保持与 Unity UI Graphic 顶点数据一致，支持顶点颜色和 CanvasGroup 透明度。
struct UIAppData
{
    float4 vertex : POSITION;
    float4 color : COLOR;
    float2 texcoord : TEXCOORD0;
    UNITY_VERTEX_INPUT_INSTANCE_ID
};

struct UIVertexData
{
    float4 vertex : SV_POSITION;
    fixed4 color : COLOR;
    float2 texcoord : TEXCOORD0;
    // 当前 RectTransform 的局部顶点坐标，只供 UI 形状计算使用。
    float4 localPosition : TEXCOORD1;
    // 保留未经过纹理变换的局部 UV，供圆角等几何效果使用，避免 Sprite Atlas UV 影响形状计算。
    float2 localTexcoord : TEXCOORD2;
    UNITY_VERTEX_OUTPUT_STEREO
};

// 统一处理 UI 顶点变换、Sprite UV 变换和 Pixel Snap。
UIVertexData UIVert(UIAppData input)
{
    UIVertexData output;
    UNITY_SETUP_INSTANCE_ID(input);
    UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);
    // 这里不使用 UnityObjectToWorld，保证效果始终以当前 RectTransform 为坐标基准。
    output.localPosition = input.vertex;
    output.vertex = UnityObjectToClipPos(input.vertex);

    #ifdef PIXELSNAP_ON
    output.vertex = UnityPixelSnap(output.vertex);
    #endif

    output.localTexcoord = input.texcoord;
    output.texcoord = TRANSFORM_TEX(input.texcoord, _MainTex);
    output.color = input.color * _Color;
    return output;
}

// 统一处理 Sprite 纹理、ETC1 外部 Alpha 和 Unity UI 的纹理偏移补偿。
fixed4 SampleUI(float2 uv)
{
    // 先执行 Unity UI 的纹理补偿，再替换 ETC1 外部 Alpha，保持与内置 UI Shader 一致。
    fixed4 color = tex2D(_MainTex, uv) + _TextureSampleAdd;

    #ifdef ETC1_EXTERNAL_ALPHA
    fixed4 externalAlpha = tex2D(_AlphaTex, uv);
    color.a = lerp(color.a, externalAlpha.r, _EnableExternalAlpha);
    #endif

    return color;
}

// 保留 RectMask2D 和 Alpha Clip 的标准 UGUI 行为。
void ApplyUIClip(float4 localPosition, inout fixed4 color)
{
    #ifdef UNITY_UI_CLIP_RECT
    color.a *= UnityGet2DClipping(localPosition.xy, _ClipRect);
    #endif

    #ifdef UNITY_UI_ALPHACLIP
    clip(color.a - 0.001h);
    #endif
}

// 返回点到圆角矩形边界的有符号距离：矩形内部为负，外部为正。
// 该距离用于生成平滑的圆角 Alpha 和描边。
float RoundedBoxDistance(float2 position, float2 halfSize, float radius)
{
    float2 distanceToCorner = abs(position) - halfSize + radius;
    return length(max(distanceToCorner, 0.0)) + min(max(distanceToCorner.x, distanceToCorner.y), 0.0) - radius;
}

// 将 0~1 UV 转换为以中心为原点的坐标。
float2 CenteredUV(float2 uv)
{
    return uv - 0.5;
}

#endif
