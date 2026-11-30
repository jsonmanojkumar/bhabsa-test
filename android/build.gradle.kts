import org.gradle.api.file.Directory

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
    project.evaluationDependsOn(":app")

    // Ensure all android modules use compileSdk 37 when their plugin is applied.
    plugins.withId("com.android.application") {
        val androidExt = extensions.getByName("android")
        (androidExt as com.android.build.api.dsl.CommonExtension).compileSdk = 37
    }
    plugins.withId("com.android.library") {
        val androidExt = extensions.getByName("android")
        (androidExt as com.android.build.api.dsl.CommonExtension).compileSdk = 37
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
