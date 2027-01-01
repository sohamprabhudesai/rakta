#include <jni.h>
#include <stdint.h>
#include <stdlib.h>

extern uint64_t rk_phone_hear(const uint8_t *folder, size_t folder_len, uint8_t *out, size_t cap);

static const size_t REPLY_BYTES = 65536;

static jbyteArray hear(JNIEnv *env, jclass cls, jbyteArray folder) {
    (void)cls;
    jsize folder_len = (*env)->GetArrayLength(env, folder);
    jbyte *path = (*env)->GetByteArrayElements(env, folder, NULL);
    uint8_t *out = malloc(REPLY_BYTES);
    jbyteArray reply = NULL;
    if (path && out) {
        uint64_t len = rk_phone_hear((const uint8_t *)path, (size_t)folder_len, out, REPLY_BYTES);
        if (len > 0 && len <= REPLY_BYTES) reply = (*env)->NewByteArray(env, (jsize)len);
        if (reply) (*env)->SetByteArrayRegion(env, reply, 0, (jsize)len, (const jbyte *)out);
    }
    if (path) (*env)->ReleaseByteArrayElements(env, folder, path, JNI_ABORT);
    free(out);
    return reply;
}

int32_t rk_phone_register(uint64_t java_vm) {
    JavaVM *vm = (JavaVM *)(uintptr_t)java_vm;
    JNIEnv *env = NULL;
    if ((*vm)->GetEnv(vm, (void **)&env, JNI_VERSION_1_6) != JNI_OK) return JNI_ERR;
    jclass cls = (*env)->FindClass(env, "io/github/sohamprabhudesai/rakta/Speech");
    if (!cls) return JNI_ERR;
    const JNINativeMethod methods[] = {{"hear", "([B)[B", hear}};
    return (*env)->RegisterNatives(env, cls, methods, 1) == JNI_OK ? JNI_VERSION_1_6 : JNI_ERR;
}
