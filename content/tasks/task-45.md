# Challenge: K8S & Terraform

> Drills lesson 33 (Kubernetes Provider). Source: [TerraformLabs](https://github.com/nirgeier/TerraformLabs/blob/main). Exam-style challenge: cluster + Terraform deployment in one sitting.

### K8S & Terraform

  **The expected answer for this question**:
  1. The tf file(s)
  2. A script which will execute the terraform code along with the command which you used to test that the deployment and the service are working as expected.
   
  #### 1. Create K8S cluster
  - Create **any** K8S cluster 
    - If you are working on Google Cloud Console with Docker and kind installed, run **kind create cluster --name tf-course --image kindest/node:v1.37.0**
    - You can also use any other K8S cluster for those task (Rancher, K3S, Kind etc)

  #### 2. Terraform 
  -  Write a Terraform code which will contain the following components:
  
      | Component     | Description                                                                                           |
      | ------------- | ----------------------------------------------------------------------------------------------------- |
      | Variable file | Define input variables as required above, you can also add your own variables if you wish             |
      | Namespace     | Namespace named "exam" (namespace should be set as input variable)                                    |
      | Deployment    | Deploy nginx container (any version) [https://hub.docker.com/_/nginx](https://hub.docker.com/_/nginx) |
      | Service       | port/target port should be defined as terraform `list` variable                                       |

  -  Add ability to change the image version using the variable file
  -  Create a service for the above deployment/pod
  -  Verify that that the container is working

  #### 3. Terraform and K8S 
  - Deploy the resources to K8S cluster
  - Verify that that the namespace exist
  - Verify that your Container is running.
