"""The mud of the riverbank, stubbornly trying to stand up."""
from clay import *


def build():
    q=Clay("earth_slime")
    b="Body"
    clay=["49201c","733420","934c2b","ac6434"]
    rich=["55221c","8e4927","a85d30"]
    # The puddle makes contact at a broad scalloped rim. The dome settles
    # over it as the creature lands, keeping the eyes and scowl on one skin.
    def skirt(x,y,z):
        a=np.arctan2(x,z)
        r=1.+.069*np.cos(7*a)+.042*np.cos(3*a)
        return np.stack((x*r,y,z*r),-1)
    q.egg(b,(0,.18,-.047),(.747,.168,.654),clay,MUD,n=42,m=15,shape=.72,bend=skirt)
    h=q.joint("Head",(0,.54,.026))
    profile=spline([[.146,.589],[.277,.705],[.454,.628],[.582,.55],[.83,.491],
                    [1.029,.445],[1.173,.356],[1.273,.223],[1.31,.118],[1.325,.001]],4)
    theta=(np.arange(44)*tau/44)[None,:]
    y=profile[:,0,None]
    w=profile[:,1,None]
    r=w*(1.+.043*np.cos(theta*5)*np.maximum(0,1.-y)+.017*np.cos(theta*3+y*7.))
    grid=np.stack([np.sin(theta)*r-.038*y,y+np.sin(theta*4)*w*.021,np.cos(theta)*r*.939+.03],axis=-1)
    q.skin(h,grid,gradient(["632d1c","834321","985027","904521","a26136"],y/1.3),MUD)
    e=q.joint("Eyes",(-.022,.775,.47),h)
    for i,s in enumerate(S):
        m=rot(-.186,s*.426,s*.27)
        p=v((s*.204-.024,.776,.469))
        def dot(pos,r,c,f=EYE):
            q.egg(e,p+m@v(pos),r,c,f,angles=(-.186,s*.426,s*.27),n=16)
        dot((0,0,0),(.179,.142,.07),"472322")
        dot((0,-.002,.015),(.161,.12,.07),"fff4ce",SATIN)
        dot((-.016*s,.002,.054),(.102,.103,.044),["cd7830","8e4816","422217"])
        dot((-.02*s,.014,.078),(.061,.079,.03),"221621")
        dot((-.044,.051,.105),(.021,.021,.014),PEARL,LAMP)
        q.stroke(h,[(s*.009-.022,.797,.522,.021),(s*.113-.02,.864,.531,.084,.078),
                    (s*.247-.02,.91,.468,.094,.087),(s*.371-.024,.922,.394,.032,.026),
                    (s*.412-.027,.863,.323,.003,.002)],rich,MUD,n=12,steps=4)
        # Melting forearms attached at the shoulder, with no rigid wrist.
        flap=q.joint("Flap"+str(i),(s*.476,.631,.017),h)
        q.stroke(flap,[(s*.367,.636,.038,.117),(s*.539,.562,.088,.161),(s*.667,.454,.192,.132),
                       (s*.728,.376,.278,.079),(s*.682,.348,.32,.004)],clay,MUD,n=13)
        for j in range(3):
            q.egg(h,(s*(.41+.045*j)-.03,.602+.055*(j%2),.419-j*.06),.027-j*.004,"663623",STONE,n=8)
    # Jagged pout and a heavy lower lip.
    mouth=[(-.291,.424,.579,.004),(-.216,.506,.557,.026),(-.15,.513,.57,.031),
           (-.105,.558,.556,.012),(-.068,.532,.58,.021),(.03,.537,.581,.022),
           (.089,.56,.559,.013),(.127,.508,.581,.031),(.205,.489,.566,.021),(.268,.424,.559,.002)]
    q.stroke(h,mouth,"2d151b",EYE,n=10,steps=3)
    q.stroke(h,[(-.205,.427,.595,.009),(-.074,.452,.621,.035),(.064,.46,.619,.033),(.184,.423,.591,.005)],rich,MUD,n=10)
    # A few grains of river gravel, rather than a separate headdress.
    g=q.joint("Crest",(-.24,1.16,-.03),h)
    for x,y,z,r in [(-.237,1.199,.109,.065),(-.315,1.15,.116,.047),(-.156,1.25,.131,.034)]:
        q.gem(g,(x,y,z),(r,.84*r,r),"785138",STONE,angles=(.05,.18,.31),n=6)
    return q
