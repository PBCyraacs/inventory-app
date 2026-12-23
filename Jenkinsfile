// What Jenkins does with each new commit on main. A stage that fails stops everything after it,
// so a broken version is never deployed.
pipeline {
  agent any
  parameters {
    booleanParam(name: 'BREAK_ME', defaultValue: false, description: 'Practice: make checkpoint 3 fail on purpose')
  }
  options {
    timeout(time: 20, unit: 'MINUTES')
  }
  environment {
    KUBECONFIG = "${WORKSPACE_TMP}/kubeconfig"     // how to reach the cluster
  }
  stages {
    stage('Code style')              { steps { sh 'tests/run.sh lint' } }
    stage('Checkpoint 1: rules')     { steps { sh 'tests/run.sh rules' } }
    stage('Checkpoint 2: database')  { steps { sh 'tests/run.sh database' } }
    stage('Checkpoint 3: practice')  { steps { sh 'BREAK_ME=$BREAK_ME tests/run.sh practice' } }
    stage('Deploy to Kubernetes') {
      steps {
        sh '''
          mkdir -p "$WORKSPACE_TMP"
          kind get kubeconfig --name inventory --internal > "$KUBECONFIG"
          k8s/deploy.sh "$(git rev-parse --short HEAD)-$BUILD_NUMBER"
        '''
      }
    }
    stage('Is it really working?') {
      steps { sh 'curl -fsS --retry 5 --retry-all-errors http://inventory-control-plane:30080/health' }
    }
  }
  post {
    always { sh 'rm -f "$KUBECONFIG"' }
  }
}
