# frozen_string_literal: true

# ユーザーとスキル情報の紐付け（UserSkill）の管理とCRUD処理を行うコントローラ
class UserSkillsController < ApplicationController
  before_action :set_user
  before_action :set_user_skill, only: %i[show update destroy]
  before_action :authorize_user!, only: %i[create update destroy]

  def index
    custom_limit = params[:limit] || 10
    @pagy, user_skills = pagy(@user.user_skills.includes(:skill), limit: custom_limit)
    render(json: {
             data: UserSkillResource.new(user_skills).serializable_hash,
             meta: @pagy.data_hash
           })
  end

  def show
    render(json: UserSkillResource.new(@user_skill).serialize)
  end

  def create
    # Skillの存在チェック(なければ ActiveRecord::RecordNotFound)
    @skill = Skill.find(user_skill_params[:skill_id])

    # 新規作成を試みる(エラーの場合は ActiveRecord::RecordInvalid)
    @user_skill = @user.user_skills.build(
      skill: @skill,
      rating: user_skill_params[:rating],
      description: user_skill_params[:description]
    )

    # 新規作成(エラーの場合は ActiveRecord::RecordInvalid)
    @user_skill.save!
    render json: UserSkillResource.new(@user_skill).serialize, status: :created
  end

  def update
    @user_skill.update!(rating: user_skill_params[:rating], description: user_skill_params[:description])
    render(json: UserSkillResource.new(@user_skill).serialize)
  end

  # DELETE /users/:user_id/skills/:id
  def destroy
    @user_skill.destroy!
  end

  private

  def set_user
    @user = User.find(params[:user_id])
  end

  def set_user_skill
    # ネストしたリソースを扱うため、skill_idではなくuser_skillsテーブルのidで検索する
    @user_skill = @user.user_skills.find(params[:id])
  end

  # フロントエンドの既存のペイロード構造を壊さないように require(:skill) のままにしています
  def user_skill_params
    params.require(:skill).permit(:skill_id, :rating, :description)
  end

  def authorize_user!
    render(json: { error: '権限がありません' }, status: :forbidden) unless @current_user == @user
  end
end
