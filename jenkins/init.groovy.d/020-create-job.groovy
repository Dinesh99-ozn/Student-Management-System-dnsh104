import jenkins.model.*
import org.jenkinsci.plugins.workflow.job.WorkflowJob
import org.jenkinsci.plugins.workflow.cps.CpsScmFlowDefinition
import hudson.plugins.git.GitSCM
import hudson.plugins.git.BranchSpec
import hudson.plugins.git.UserRemoteConfig

def instance = Jenkins.get()
def jobName = "student-management-local"

if (instance.getItem(jobName) == null) {
    def job = instance.createProject(WorkflowJob.class, jobName)

    def remoteConfigs = [new UserRemoteConfig("/workspace/student-management", null, null, null)]
    def scm = new GitSCM(remoteConfigs, [new BranchSpec("*/master")], false, [], null, null, [])

    // Uses Jenkinsfile.local: Checkout -> Validate -> Unit tests only.
    // The AWS/EB/S3 stages come from Jenkinsfile and get wired in once
    // GitHub + AWS are set up.
    def flowDef = new CpsScmFlowDefinition(scm, "Jenkinsfile.local")
    flowDef.setLightweight(true)

    job.setDefinition(flowDef)
    job.save()

    println "Created pipeline job: ${jobName}"
} else {
    println "Job ${jobName} already exists, skipping creation."
}
