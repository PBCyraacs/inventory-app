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
          tag="$(git rev-parse --short HEAD)-$BUILD_NUMBER"

          # The same steps as by hand (k8s/LEARN.md): build, load, change the version in the files, apply.
          docker build -q --target app -t "inventory-app:$tag" .
          docker build -q --target web -t "inventory-web:$tag" .
          kind load docker-image --name inventory "inventory-app:$tag" "inventory-web:$tag"
          docker rmi "inventory-app:$tag" "inventory-web:$tag"
          sed -i -E "s/(image: inventory-(app|web)):[^ ]+/\\1:$tag/" k8s/manifests/*.yaml
          kubectl -n inventory apply -f k8s/manifests/
          kubectl -n inventory rollout status deployment/app --timeout=180s
          kubectl -n inventory rollout status deployment/web --timeout=120s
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
