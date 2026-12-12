#define PRINT (*(volatile int *)0x100)   // writing here = "printing"

int fibbo(int n){
    if(n <= 1){
        return n;
    }
    else{
        return fibbo(n - 1) + fibbo(n - 2);
    }
}

int main(void){
    volatile int x = 10;                 // no keyboard, so x is fixed in the code
    for(int i = 0 ; i < x ; i++){
        PRINT = fibbo(i);                // instead of printf("%d ", fibbo(i));
    }
    return 0;
}