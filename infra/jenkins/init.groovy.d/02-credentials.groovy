// Crée les Credentials "registry-credentials" (Username with password)
// à partir des variables REGISTRY_USER / REGISTRY_PASSWORD du fichier infra/.env
import jenkins.model.Jenkins
import com.cloudbees.plugins.credentials.CredentialsScope
import com.cloudbees.plugins.credentials.SystemCredentialsProvider
import com.cloudbees.plugins.credentials.domains.Domain
import com.cloudbees.plugins.credentials.impl.UsernamePasswordCredentialsImpl

def id = 'registry-credentials'
def provider = SystemCredentialsProvider.getInstance()
def exists = provider.getCredentials().any { it.id == id }

if (!exists) {
    def creds = new UsernamePasswordCredentialsImpl(
            CredentialsScope.GLOBAL,
            id,
            'Registre Docker privé (localhost:5000)',
            System.getenv('REGISTRY_USER'),
            System.getenv('REGISTRY_PASSWORD'))
    provider.getStore().addCredentials(Domain.global(), creds)
    provider.save()
    println "Credentials ${id} créés"
}
