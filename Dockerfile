# ---------- Base OS ----------
FROM ubuntu:20.04

# ---------- System Setup ----------
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y \
    python3.9 python3.9-venv python3.9-dev python3-pip \
    git wget tar glew-utils libglfw3 libglew-dev \
    libosmesa6-dev libgl1-mesa-glx patchelf \
    && rm -rf /var/lib/apt/lists/*

# ---------- Python Environment ----------
RUN python3.9 -m venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"
RUN pip install --upgrade pip setuptools wheel joblib

# ---------- Clone and Install Repos ----------
WORKDIR /workspace
RUN git clone https://github.com/TBBristol/contrastive-successor-features.git
WORKDIR /workspace/contrastive-successor-features
RUN apt-get update && apt-get install -y build-essential cmake swig
RUN sed -i '/^install==/d' requirements.txt 
RUN pip install -r requirements.txt --no-deps || (cat requirements.txt && exit 1)
RUN pip install -e .
RUN pip install -e garaged

# ---------- MuJoCo Setup ----------
RUN mkdir -p /root/.mujoco && \
    cd /root/.mujoco && \
    wget https://github.com/deepmind/mujoco/releases/download/2.1.0/mujoco210-linux-x86_64.tar.gz && \
    tar -xf mujoco210-linux-x86_64.tar.gz

# ---------- MuJoCo-Py Installation ----------
WORKDIR /workspace
RUN git clone https://github.com/openai/mujoco-py.git && \
    cd mujoco-py && \
    python setup.py develop

# ---------- Environment Variables ----------
ENV MUJOCO_GL=egl
ENV PYOPENGL_PLATFORM=egl
ENV MJLIB_PATH=/root/.mujoco/mujoco210/bin/libmujoco210.so
ENV MUJOCO_PY_MUJOCO_PATH=/root/.mujoco/mujoco210
ENV LD_LIBRARY_PATH="$LD_LIBRARY_PATH:/root/.mujoco/mujoco210/bin"
ENV CPATH=/opt/venv/include


#FIXES
RUN pip install --force-reinstall "joblib==1.1.0" "cloudpickle==2.0.0"

# ---------- NVIM Setup ----------
# Remove old neovim and install the latest stable release
RUN apt-get purge -y neovim && \
    apt-get update && apt-get install -y curl git nodejs npm libfuse2
RUN curl -L -o nvim.appimage https://github.com/neovim/neovim/releases/download/v0.10.2/nvim.appimage && \
    chmod u+x nvim.appimage && \
    ./nvim.appimage --appimage-extract && \
    mv squashfs-root /opt/nvim && \
    ln -sf /opt/nvim/AppRun /usr/local/bin/nvim
COPY nvim /root/.config/nvim
# Install vim-plug for root
RUN curl -fLo /root/.local/share/nvim/site/autoload/plug.vim --create-dirs \
      https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim


# ---------- Default Command ----------
WORKDIR /workspace/contrastive-successor-features
CMD ["/bin/bash"]


