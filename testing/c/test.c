#define PRINT (*(volatile int *)0x100)   

int fibbo(int n){
    if(n <= 1){
        return n;
    }
    else{
        return fibbo(n - 1) + fibbo(n - 2);
    }
}

int main(void){
    volatile int x = 10;                 
    for(int i = 0 ; i < x ; i++){
        PRINT = fibbo(i);               
    }
    return 0;
}