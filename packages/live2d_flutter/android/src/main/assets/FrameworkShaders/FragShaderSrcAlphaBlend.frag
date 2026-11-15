/**
 * Copyright(c) Live2D Inc. All rights reserved.
 *
 * Use of this source code is governed by the Live2D Open Software license
 * that can be found at https://www.live2d.com/eula/live2d-open-software-license-agreement_en.html.
 */

// Gates AlphaBlend() on CSM_ALPHA_BLEND_MODE:
//   0 Over, 1 Atop, 2 Out, 3 ConjointOver, 4 DisjointOver.
// When the define is missing or unknown, Over is used.

#if defined(CSM_ALPHA_BLEND_MODE)

#if CSM_ALPHA_BLEND_MODE == 1
vec4 AlphaBlend(vec3 color, vec4 colorSource, vec4 colorDestination)
{
    vec3 parameter = vec3(colorSource.a * colorDestination.a, 0.0, colorDestination.a * (1.0 - colorSource.a));
    vec3 rgb = color * parameter.x + colorSource.rgb * parameter.y + colorDestination.rgb * parameter.z;
    float alpha = parameter.x + parameter.y + parameter.z;
    return vec4(rgb, alpha);
}
#elif CSM_ALPHA_BLEND_MODE == 2
vec4 AlphaBlend(vec3 color, vec4 colorSource, vec4 colorDestination)
{
    vec3 parameter = vec3(0.0, 0.0, colorDestination.a * (1.0 - colorSource.a));
    vec3 rgb = color * parameter.x + colorSource.rgb * parameter.y + colorDestination.rgb * parameter.z;
    float alpha = parameter.x + parameter.y + parameter.z;
    return vec4(rgb, alpha);
}
#elif CSM_ALPHA_BLEND_MODE == 3
vec4 AlphaBlend(vec3 color, vec4 colorSource, vec4 colorDestination)
{
    vec3 parameter = vec3(min(colorSource.a, colorDestination.a), max(colorSource.a - colorDestination.a, 0.0), max(colorDestination.a - colorSource.a, 0.0));
    vec3 rgb = color * parameter.x + colorSource.rgb * parameter.y + colorDestination.rgb * parameter.z;
    float alpha = parameter.x + parameter.y + parameter.z;
    return vec4(rgb, alpha);
}
#elif CSM_ALPHA_BLEND_MODE == 4
vec4 AlphaBlend(vec3 color, vec4 colorSource, vec4 colorDestination)
{
    vec3 parameter = vec3(max(colorSource.a + colorDestination.a - 1.0, 0.0), min(colorSource.a, 1.0 - colorDestination.a), min(colorDestination.a, 1.0 - colorSource.a));
    vec3 rgb = color * parameter.x + colorSource.rgb * parameter.y + colorDestination.rgb * parameter.z;
    float alpha = parameter.x + parameter.y + parameter.z;
    return vec4(rgb, alpha);
}
#else
// Over (also used as default)
vec4 AlphaBlend(vec3 color, vec4 colorSource, vec4 colorDestination)
{
    vec3 parameter = vec3(colorSource.a * colorDestination.a, colorSource.a * (1.0 - colorDestination.a), colorDestination.a * (1.0 - colorSource.a));
    vec3 rgb = color * parameter.x + colorSource.rgb * parameter.y + colorDestination.rgb * parameter.z;
    float alpha = parameter.x + parameter.y + parameter.z;
    return vec4(rgb, alpha);
}
#endif

#else
vec4 AlphaBlend(vec3 color, vec4 colorSource, vec4 colorDestination)
{
    vec3 parameter = vec3(colorSource.a * colorDestination.a, colorSource.a * (1.0 - colorDestination.a), colorDestination.a * (1.0 - colorSource.a));
    vec3 rgb = color * parameter.x + colorSource.rgb * parameter.y + colorDestination.rgb * parameter.z;
    float alpha = parameter.x + parameter.y + parameter.z;
    return vec4(rgb, alpha);
}
#endif
