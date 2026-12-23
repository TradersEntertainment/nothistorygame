import sys; sys.argv=['x','-856','-416','40']
sys.path.insert(0,'/home/user/nothistorygame/docs/_kanit_semt/s2/arac')
from kroki import S,uz,J,G
def sokak(x0,x1,z0,z1):
    n=0
    i=int((x0-J['x0'])/G)
    while J['x0']+(i+.5)*G<=x1+.1:
        cx=J['x0']+(i+.5)*G
        j=int((z0-J['z0'])/G)
        while J['z0']+(j+.5)*G<=z1+.1:
            cz=J['z0']+(j+.5)*G
            if cx>=x0-.1 and cz>=z0-.1 and any(uz((cx,cz),a,b)<=h+.3 for a,b,h in S): n+=1
            j+=1
        i+=1
    return n
