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
    if (name != "app") {
        afterEvaluate {
            extensions.findByName("android")?.let {
                (it as com.android.build.api.dsl.LibraryExtension).compileSdk = 36
            }
        }
    }
}
subprojects {
    tasks.matching { it.name.startsWith("lintVital") || it.name == "lintReportRelease" }.configureEach { enabled = false }
}
subprojects {
    project.evaluationDependsOn(":app")
}
// flutter_local_notifications pulls androidx.core 1.19, whose AAR metadata
// demands compileSdk 37. Every module here compiles against 36, so the version
// is pinned for the plugins as well, not only for the app.
subprojects {
    configurations.all {
        resolutionStrategy {
            force("androidx.core:core:1.16.0", "androidx.core:core-ktx:1.16.0")
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
