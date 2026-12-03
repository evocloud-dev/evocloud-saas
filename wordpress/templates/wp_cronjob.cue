// SPDX-License-Identifier: Apache-2.0

package templates

import (
	batchv1 "k8s.io/api/batch/v1"
	corev1 "k8s.io/api/core/v1"
)

#WpCronJob: batchv1.#CronJob & {
	#config: #Config

	apiVersion: "batch/v1"
	kind:       "CronJob"
	metadata: {
		name:      "\(#config.#fullname)-wp-cron"
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.#labels {
				(k): v
			}
			"app.kubernetes.io/component": "wp-cron"
		}
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	spec: batchv1.#CronJobSpec & {
		schedule:                   #config.wpCron.cronJob.schedule
		suspend:                    #config.wpCron.cronJob.suspend
		concurrencyPolicy:          #config.wpCron.cronJob.concurrencyPolicy
		successfulJobsHistoryLimit: #config.wpCron.cronJob.successfulJobsHistoryLimit
		failedJobsHistoryLimit:     #config.wpCron.cronJob.failedJobsHistoryLimit
		jobTemplate: spec: {
			backoffLimit: #config.wpCron.cronJob.backoffLimit
			template: {
				metadata: {
					labels: {
						for k, v in #config.#selectorLabels {
							(k): v
						}
						"app.kubernetes.io/component": "wp-cron"
					}
					if len(#config.wpCron.cronJob.podAnnotations) > 0 {
						annotations: #config.wpCron.cronJob.podAnnotations
					}
				}
				spec: corev1.#PodSpec & {
					restartPolicy:                "OnFailure"
					serviceAccountName:           #config.#serviceAccountName
					automountServiceAccountToken: #config.serviceAccount.automountServiceAccountToken
					if len(#config.wpCron.cronJob.nodeSelector) > 0 {
						nodeSelector: #config.wpCron.cronJob.nodeSelector
					}
					if #config.wpCron.cronJob.affinity != _|_ {
						affinity: #config.wpCron.cronJob.affinity
					}
					if len(#config.wpCron.cronJob.tolerations) > 0 {
						tolerations: #config.wpCron.cronJob.tolerations
					}
					containers: [
						{
							name:            "wp-cron"
							image:           #config.wpCron.cronJob.image.reference
							imagePullPolicy: #config.wpCron.cronJob.image.pullPolicy
							securityContext: {
								allowPrivilegeEscalation: false
								capabilities: drop: ["ALL"]
							}
							args: [
								"--fail",
								"--silent",
								"--show-error",
								"http://\(#config.#fullname).\(#config.metadata.namespace).svc.cluster.local:\(#config.service.port)/wp-cron.php?doing_wp_cron",
							]
							if #config.wpCron.cronJob.resources != _|_ {
								resources: #config.wpCron.cronJob.resources
							}
						},
					]
				}
			}
		}
	}
}
