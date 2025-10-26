//------------------------------------------------------
// MAYA Specific Shader Utilities
//------------------------------------------------------

// inverse UV Coordinates vertically
float2 inverseUV(float2 uv)
{
    return float2(uv.x, 1.0 - uv.y);
}

//srgbToLinear
float3 srgbToLinear(float3 color)
{
    return 0.012522878 * color + 0.682171111 * color * color + 0.305306011 * color * color * color;
}


// Transformation matrices provided by Maya
float4x4 World                  : World; //world space
float4x4 Wvp                    : WorldViewProjection; //clip space or screen space
float4x4 WorldInvTnps  : WorldInverseTranspose;

// UI
float3 gSurfaceColor : DIFFUSE <
    string UIName   = "Surface Color";
    string UIWidget = "Color";
> = {1.0f, 0.0f, 0.0f};

Texture2D gDiffuseMap : DiffuseMap <
    string UIName = "Diffuse Map";
    string texturetype = "2D";
>;

Texture2D gNormalMap : NormalMap <
    string UIName = "Normal Map";
    string texturetype = "2D";
>;


// Light info

float4 light1Pos : POSITION<
    string UIName = "Light Position";
    string Object = "PointLight";
    string Space = "World";
    int refID = 0;
>;

float4 light1Color : LIGHTCOLOR<
    int refID = 0;
>;



//texture sampler
SamplerState diffuseMapSampler {
    Filter = MIN_MAG_MIP_LINEAR;
    AddressU = Wrap;
    AddressV = Wrap;
};

// Vertex input
struct appdata
{
    float4 position : POSITION;
    float2 texCoord : TEXCOORD0;
    float4 normal   : NORMAL;
    float3 binormal : BINORMAL;
    float3 tangent  : TANGENT;
};

// Vertex to pixel output
struct vertexOutput
{
    float4 position     : SV_POSITION;
    float2 texCoord     : TEXCOORD0;
    float3 worldNormal  : TEXCOORD1;
    float3 worldBiNormal: TEXCOORD2;
    float3 worldTangent : TEXCOORD3;
    float3 lightVec     : TEXCOORD4;
    float4 diffuse      : COLOR;
};




//------------------------------------------------------
// Vertex Shader
//------------------------------------------------------
vertexOutput VS(appdata IN)
{
    vertexOutput OUT;
    OUT.position      = mul(IN.position, Wvp);
    OUT.texCoord      = IN.texCoord;

    // convert to world space
    OUT.worldNormal   = mul(IN.normal, WorldInvTnps).xyz;
    OUT.worldBiNormal = mul(IN.binormal, WorldInvTnps).xyz;
    OUT.worldTangent  = mul(IN.tangent, WorldInvTnps).xyz;

    float3 worldSpaceVertexPosition = mul(IN.position, World);   //Convert vertex to world space

    OUT.lightVec = normalize(light1Pos.xyz - worldSpaceVertexPosition); //calculate light vector and normalize it

    //float3 N = mul(IN.normal, World); // convert vertex normals to world space

    //float brightness = dot (N, lightVec); // dot product light vec and surface normal

    //float brightnessClamped = max (brightness, 0); // avoiding negative value

    //OUT.diffuse = brightnessClamped * light1Color;

    
    return OUT;
}

//------------------------------------------------------
// Pixel Shader
//------------------------------------------------------
float4 PS(vertexOutput IN) : SV_Target
{
    float4 col = float4(gSurfaceColor, 1.0f);
    float4 textureColor = gDiffuseMap.Sample(diffuseMapSampler, inverseUV(IN.texCoord));
    float3 normalMap = gNormalMap.Sample(diffuseMapSampler, inverseUV(IN.texCoord)).xyz * 2.0 - 1.0;
    normalMap = normalize(normalMap);


    float3 worldNormal = IN.worldNormal;
    float3 worldBiNormal = IN.worldBiNormal;
    float3 worldTangent = IN.worldTangent;

    float3x3 TBN = float3x3(normalize(worldTangent), normalize(worldBiNormal), normalize(worldNormal));
    float3 N = mul(normalMap, TBN);
    //float3 N = normalize(worldNormal);

    float brightness = dot (N, IN.lightVec); // dot product light vec and surface normal

    float brightnessClamped = max (brightness, 0); // avoiding negative value

    float3 diffuse = brightnessClamped * light1Color;

    textureColor.rgb *= diffuse;
    textureColor.rgb = srgbToLinear(textureColor.rgb);
    return textureColor;

}

//------------------------------------------------------
// Technique (DirectX 11)
//------------------------------------------------------
technique11 FlatColor
{
    pass P0
    {
        SetVertexShader( CompileShader( vs_5_0, VS() ) );
        SetPixelShader ( CompileShader( ps_5_0, PS() ) );
    }
}
