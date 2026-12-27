import sys,os; sys.path.insert(0,'C:/oyun/ot/tools/yuz'); sys.path.insert(0,'C:/oyun/ot/tools/model')
import numpy as np
from ortak import yukle,doku,kaynat,agirlik,cizdoku
from glb import oku,acc,ekle,yaz
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
def bilesen(n,I):
    a=np.concatenate([I[:,0],I[:,1]]); b=np.concatenate([I[:,1],I[:,2]])
    return connected_components(coo_matrix((np.ones(len(a)),(a,b)),(n,n)),directed=False)[1]
