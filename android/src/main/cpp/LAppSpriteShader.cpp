/**
 * Copyright(c) Live2D Inc. All rights reserved.
 *
 * Use of this source code is governed by the Live2D Open Software license
 * that can be found at https://www.live2d.com/eula/live2d-open-software-license-agreement_en.html.
 */

#include "LAppSpriteShader.hpp"
#include <Utils/CubismDebug.hpp>
#include "LAppSettings.hpp"
#include "LAppPal.hpp"
#include "LAppLive2DManager.hpp"
#include "LAppDelegate.hpp"

LAppSpriteShader::LAppSpriteShader() {
    _programId = CreateShader();
}

LAppSpriteShader::~LAppSpriteShader() {
    if (_programId != 0) {
        glDeleteProgram(_programId);
    }
}

GLuint LAppSpriteShader::GetShaderId() const {
    return _programId;
}

GLuint LAppSpriteShader::CreateShader() {

    // AppPath는 LAppLive2DManager에서 가져온다.
    Csm::csmString nativeTempDir = LAppSettings::NativeTempDir.c_str();

    // Log the NativeTempDir
    CubismLogInfo("NativeTempDir: %s", nativeTempDir.GetRawString());

    // シェーダーのパスの作成
    // appPath도 추가한다.
    Csm::csmString vertShaderFile(nativeTempDir);
    vertShaderFile += LAppSettings::ShaderPath;
    vertShaderFile += LAppSettings::VertShaderName;

    Csm::csmString fragShaderFile(nativeTempDir);
    fragShaderFile += LAppSettings::ShaderPath;
    fragShaderFile += LAppSettings::FragShaderName;

    // Log the path
    CubismLogInfo("Shader path: %s", vertShaderFile.GetRawString());
    CubismLogInfo("Shader path: %s", fragShaderFile.GetRawString());

    // シェーダーのコンパイル
    GLuint vertexShaderId = CompileShader(vertShaderFile, GL_VERTEX_SHADER);
    GLuint fragmentShaderId = CompileShader(fragShaderFile, GL_FRAGMENT_SHADER);

    if (!vertexShaderId || !fragmentShaderId) {
        if (vertexShaderId) glDeleteShader(vertexShaderId);
        if (fragmentShaderId) glDeleteShader(fragmentShaderId);
        return 0;
    }

    //プログラムオブジェクトの作成
    GLuint programId = glCreateProgram();
    glAttachShader(programId, vertexShaderId);
    glAttachShader(programId, fragmentShaderId);

    // リンク
    glLinkProgram(programId);

    GLint linked;
    glGetProgramiv(programId, GL_LINK_STATUS, &linked);
    if (!linked) {
        GLint infoLen = 0;
        glGetProgramiv(programId, GL_INFO_LOG_LENGTH, &infoLen);
        if (infoLen > 1) {
            char *infoLog = (char *) malloc(sizeof(char) * infoLen);
            glGetProgramInfoLog(programId, infoLen, NULL, infoLog);
            CubismLogError("Error linking program: %s", infoLog);
            free(infoLog);
        }
        glDeleteShader(vertexShaderId);
        glDeleteShader(fragmentShaderId);
        glDeleteProgram(programId);
        return 0;
    }

    glUseProgram(programId);

    // 不要になったシェーダーオブジェクトの削除
    glDeleteShader(vertexShaderId);
    glDeleteShader(fragmentShaderId);

    return programId;
}


bool LAppSpriteShader::CheckShader(GLuint shaderId) {
    GLint status;
    GLint logLength;
    glGetShaderiv(shaderId, GL_INFO_LOG_LENGTH, &logLength);
    if (logLength > 0) {
        GLchar *log = reinterpret_cast<GLchar *>(CSM_MALLOC(logLength));
        glGetShaderInfoLog(shaderId, logLength, &logLength, log);
        CubismLogError("Shader compile log: %s", log);
        CSM_FREE(log);
    }

    glGetShaderiv(shaderId, GL_COMPILE_STATUS, &status);
    if (status == GL_FALSE) {
        glDeleteShader(shaderId);
        return false;
    }

    return true;
}

GLuint LAppSpriteShader::CompileShader(Csm::csmString filename, GLenum shaderType) {
    // ファイル読み込み
    Csm::csmSizeInt bufferSize = 0;
    const char *shaderString = reinterpret_cast<const char *>(LAppPal::LoadFileAsBytes(
            filename.GetRawString(), &bufferSize));
    if (shaderString == nullptr || bufferSize == 0) {
        CubismLogError("Unable to load shader: %s", filename.GetRawString());
        return 0;
    }
    const GLint glSize = (GLint) bufferSize;

    // コンパイル
    GLuint shaderId = glCreateShader(shaderType);
    glShaderSource(shaderId, 1, &shaderString, &glSize);
    glCompileShader(shaderId);

    // 読み込んだシェーダー文字列の開放
    LAppPal::ReleaseBytes(reinterpret_cast<Csm::csmByte *>(const_cast<char *>(shaderString)));

    if (!CheckShader(shaderId)) {
        return 0;
    }

    return shaderId;
}
