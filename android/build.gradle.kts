import org.gradle.api.tasks.Delete
import org.gradle.api.file.Directory

// -------------------------------------------------------
// 🔥 Firebase + Google Services Setup
// -------------------------------------------------------
buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        // ✅ Required for Firebase plugin
        classpath("com.google.gms:google-services:4.4.1")
    }
}

// -------------------------------------------------------
// 🔧 Default repositories for all modules
// -------------------------------------------------------
allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// -------------------------------------------------------
// 🏗 Custom build directory setup (from your original code)
// -------------------------------------------------------
val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
    project.evaluationDependsOn(":app")
}

// -------------------------------------------------------
// 🧹 Clean task
// -------------------------------------------------------
tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
