#include<stdio.h>


int fibbo(int n){
    if(n <= 1){
        return n;
    }
    else{
        return fibbo(n - 1) + fibbo(n - 2);
    }
}

int main(){
    int x;
    printf("Enter the number");
    scanf("%d" ,&x);
    int ans = 0;
    //ans = fibbo(x);
    for(int i = 0 ; i < x ; i++){
        printf("%d ", fibbo(i));
    }
    printf("\n");
    return 0;
}