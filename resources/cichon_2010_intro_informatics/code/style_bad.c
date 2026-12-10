#include <stdio.h>
#include <math.h>
#define SG 9.81
float CS(float h){return(sqrt(2.0*h/SG));}float P(float
h){return(SG*CS(h));}float Vk(float v){return(3.6*v);}
int main(){float w;scanf("%f",&w);printf("%0.2f %0.2f"
" %0.2f\n",CS(w),P(w),Vk(P(w)));}
