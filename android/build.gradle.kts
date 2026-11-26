allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    /*
     * Hold every plugin to one compileSdk.
     *
     * Plugins pin their own, and they do not move together: file_picker still
     * compiles against android-34 while flutter_plugin_android_lifecycle,
     * which it depends on, demands 36 or later. The build then fails deep
     * inside a dependency the app never names, with a message that reads as
     * if this project were the one out of date.
     *
     * compileSdk only governs which APIs may be compiled against. minSdk
     * still decides which phones can install the app, so raising this narrows
     * nothing for the user.
     *
     * Registered before evaluationDependsOn below, which forces evaluation on
     * the spot — afterEvaluate on an already-evaluated project is an error.
     */
    afterEvaluate {
        extensions.findByName("android")?.let { android ->
            if (android is com.android.build.gradle.BaseExtension) {
                android.compileSdkVersion(36)
            }
        }
    }

    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
