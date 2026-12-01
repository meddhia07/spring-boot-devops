// Jenkins de TP : accessible uniquement depuis ce poste (port lié à 127.0.0.1),
// donc sans écran de connexion.
import jenkins.model.Jenkins
import hudson.security.AuthorizationStrategy
import hudson.security.SecurityRealm

def jenkins = Jenkins.get()
jenkins.setSecurityRealm(SecurityRealm.NO_AUTHENTICATION)
jenkins.setAuthorizationStrategy(new AuthorizationStrategy.Unsecured())
jenkins.setNumExecutors(2)
jenkins.save()
