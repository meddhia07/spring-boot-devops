// Crée le job Pipeline "spring-boot-devops" (Pipeline script from SCM -> Jenkinsfile)
// qui lit le dépôt Git monté dans /src, puis lance un premier build.
import jenkins.model.Jenkins
import hudson.plugins.git.BranchSpec
import hudson.plugins.git.GitSCM
import org.jenkinsci.plugins.workflow.cps.CpsScmFlowDefinition
import org.jenkinsci.plugins.workflow.job.WorkflowJob

def jenkins = Jenkins.get()
def name = 'spring-boot-devops'

if (jenkins.getItem(name) == null) {
    def scm = new GitSCM(
            GitSCM.createRepoList('file:///src', null),
            [new BranchSpec('*/main')],
            null, null, [])
    def definition = new CpsScmFlowDefinition(scm, 'Jenkinsfile')
    definition.setLightweight(false)

    def job = jenkins.createProject(WorkflowJob, name)
    job.setDescription('Atelier 4 - Automatisation du processus CD avec Jenkinsfile')
    job.setDefinition(definition)
    job.save()
    job.scheduleBuild2(10)
    println "Job ${name} créé, premier build planifié"
}
