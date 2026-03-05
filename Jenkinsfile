pipeline {
    agent any

    environment {
        // מזהה ה-Credentials שהגדרת ב-Manage Jenkins
        AWS_ACCESS_KEY_ID     = credentials('AWS_ACCESS_KEY_ID')
        AWS_SECRET_ACCESS_KEY = credentials('AWS_SECRET_ACCESS_KEY')
        AWS_DEFAULT_REGION    = 'us-east-1'

        // הגדרת הנתיב המוחלט בשרת הלינוקס שבו נמצא ה-Docker
        TARGET_CONFIG_PATH = "/home/admin/ctf-project/CTFd/CTFd/plugins/reachability/target_config.json"
    }

    parameters {
        booleanParam(name: 'DESTROY_INFRA', defaultValue: false, description: 'Check this to destroy AWS infrastructure')
    }

    stages {
        stage('Infrastructure Provisioning') {
            when { expression { return !params.DESTROY_INFRA } }
            steps {
                dir('terraform') {
                    sh 'terraform init'
                    // הזרקת שם המפתח כדי למנוע בקשת קלט (Input) מג'נקינס
                    sh 'terraform apply -var="key_name=global2" -auto-approve'
                }
            }
        }

        stage('Update Plugin Configuration') {
			when { expression { return !params.DESTROY_INFRA } }
			steps {
				script {                      
					// 1. שליפת נתונים - מוגדרים בטווח של ה-script כולו
					def targetIp = sh(script: "terraform -chdir=terraform output -raw vulnerable_instance_public_ip", returnStdout: true).trim()
					def targetFlag = sh(script: "terraform -chdir=terraform output -raw generated_flag", returnStdout: true).trim()

					// --- הגדרת נתיבים כאן (מחוץ ל-withCredentials) כדי שיהיו זמינים לכל ה-Stage ---
					def configDir = "CTFd/CTFd/plugins/reachability"
					def absolutePath = "${env.WORKSPACE}/${configDir}/target_config.json"

					if (targetIp == null || targetIp == "") {
						error "שגיאה: לא הצלחתי לשלוף את ה-IP מהטרהפורם!"
					}

					echo "Waiting 60 seconds for instance ${targetIp} to boot..."
					sleep 90

					withCredentials([file(credentialsId: 'aws-ssh-key', variable: 'SSH_KEY')]) {
						// 2. משיכת הסטטוס
						def vulnStatus = sh(script: "ssh -o StrictHostKeyChecking=no -i ${SSH_KEY} ubuntu@${targetIp} 'cat /tmp/vuln_status.txt'", returnStdout: true).trim()
						
						// 3. יצירת התיקייה ב-Workspace (חשוב מאוד לניידות!)
						sh "mkdir -p ${configDir}"

						// 4. יצירת תוכן ה-JSON
						def jsonContent = "{\"target_ip\": \"${targetIp}\",\"vulnerability\": \"${vulnStatus}\",\"target_flag\": \"${targetFlag}\", \"status\": \"active\"}"

						// 5. כתיבה לקובץ
						sh "echo '${jsonContent}' > ${absolutePath}"
						sh "chmod 644 ${absolutePath}"
					}

					// עכשיו ה-echo הזה יעבוד כי absolutePath מוגדר בטווח הנכון
					echo "-------------------------------------------"
					echo "SUCCESS: Config file updated at: ${absolutePath}"
					echo "Target IP is: ${targetIp}"
					echo "SUCCESS: Flag and Vulnerability Status updated."
					echo "-------------------------------------------"
				}
			}
		}

        stage('Clean Up / Destroy') {
			// השלב ירוץ רק אם סימנת ב-Jenkins שאתה רוצה להשמיד את התשתית
			when { expression { return params.DESTROY_INFRA } }
			
			steps {
				dir('terraform') {
					sh 'terraform init'
					// שימוש במשתנה שמוגדר ב-variables.tf במקום ערך קשיח
					sh 'terraform destroy -auto-approve'
				}
			}
		}
    }

    post {
        always {
            echo "התהליך הסתיים."
        }
    }
}