# frozen_string_literal: true

class ManagedAccountsController < ApplicationController
  def new
    @user = User.new(kind: :managed)
    @rooms = Room.includes(:user).order(:number)
    authorize! :create, @user
  end

  def edit
    @user = User.managed.find_by!(username: params[:username])
    @rooms = Room.includes(:user).order(:number)
    authorize! :update, @user
  end

  def create
    @user = User.new(**managed_account_params, kind: :managed)
    @rooms = Room.includes(:user).order(:number)
    authorize! :create, @user

    if @user.save
      flash[:success] = 'Managed account created!'
      redirect_to @user
    else
      render 'new', status: :unprocessable_entity
    end
  end

  def update
    @user = User.managed.find_by!(username: params[:username])
    @rooms = Room.includes(:user).order(:number)
    authorize! :update, @user

    if @user.update(managed_account_params)
      flash[:success] = 'Managed account updated!'
      redirect_to @user
    else
      render 'edit', status: :unprocessable_entity
    end
  end

  private

  def managed_account_params
    params.expect(user: [:firstname, :lastname, :email, :username, :room_number, :room_override, :manager_id])
  end
end
