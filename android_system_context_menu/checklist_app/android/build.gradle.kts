allprojects {
    repositories {
        val localEmbeddingRepo = rootProject.file("../../embedding_repo")
        if (localEmbeddingRepo.exists()) {
            exclusiveContent {
                forRepository { maven { url = uri(localEmbeddingRepo) } }
                filter { includeModuleByRegex("io\\.flutter", "flutter_embedding_.*") }
            }
        }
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
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
